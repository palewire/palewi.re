"""Tests for the documentation site list and its live check, without network access."""

import json
import re
from pathlib import Path

import pytest

from coltrane.content_loaders import load_docs
from scripts.verify_docs_sites import SITES_PATH, Reply, SiteChecker, main


def _healthy(url: str) -> Reply:
    """Answer as a working site does.

    Args:
        url: Requested address.

    Returns:
        A page for addresses ending in a slash, otherwise a redirect to one.

    Examples:
        >>> _healthy("https://palewi.re/docs/cpi").status
        302
    """
    if url.endswith("/"):
        return Reply(200)
    return Reply(302, url.removeprefix("https://palewi.re") + "/")


def test_master_list_is_sorted_and_unique() -> None:
    """Keep the list easy to edit.

    Args:
        None.

    Returns:
        None. Asserts plain, sorted names without repeats.

    Examples:
        Adding a site out of order fails this test.
    """
    sites = json.loads(SITES_PATH.read_text(encoding="utf-8"))
    assert sites == sorted(set(sites))
    assert all(re.fullmatch(r"[a-z0-9_-]+", site) for site in sites)


def test_every_catalogued_docs_site_is_routed() -> None:
    """Catch a site added to docs.yaml without a route.

    Args:
        None.

    Returns:
        None. Asserts each palewi.re/docs entry is on the master list.

    Examples:
        A new `https://palewi.re/docs/example/` entry needs `example` listed.
    """
    sites = set(json.loads(SITES_PATH.read_text(encoding="utf-8")))
    catalogued = {
        match.group(1) for doc in load_docs() if (match := re.match(r"https://palewi\.re/docs/([^/]+)", doc.url))
    }
    assert catalogued - sites == set()


@pytest.mark.parametrize(
    ("page", "redirect", "expected"),
    [
        (Reply(403), Reply(302, "/docs/cpi/"), "expected 200, received 403"),
        (Reply(200), Reply(404), "received 404"),
        (Reply(200), Reply(302, "/cpi/"), "received 302 /cpi/"),
    ],
)
def test_checker_reports_broken_sites(page: Reply, redirect: Reply, expected: str) -> None:
    """Report a missing page, a missing redirect and a redirect to the wrong place.

    Args:
        page: Reply for the address with a trailing slash.
        redirect: Reply for the address without one.
        expected: Text the problem should contain.

    Returns:
        None. Asserts the problem is described.

    Examples:
        A redirect that drops /docs is reported.
    """
    checker = SiteChecker(fetch=lambda url: page if url.endswith("/") else redirect, attempts=2, wait_seconds=0)
    assert expected in checker.problem("cpi")


def test_checker_waits_a_minute_for_a_new_route(monkeypatch: pytest.MonkeyPatch) -> None:
    """Give a route that was just deployed time to take effect.

    Args:
        monkeypatch: Patching helper supplied by pytest.

    Returns:
        None. Asserts the check passes after a minute of failures.

    Examples:
        A redirect that starts working on the fifth try is not reported.
    """
    waits: list[float] = []
    monkeypatch.setattr("scripts.verify_docs_sites.time.sleep", waits.append)
    checker = SiteChecker(fetch=lambda url: _healthy(url) if len(waits) == 4 else Reply(404))

    assert checker.problem("cpi") == ""
    assert sum(waits) == 60


def test_main_exit_code(tmp_path: Path) -> None:
    """Fail when any site fails, and check a nested page where there is no home page.

    Args:
        tmp_path: Temporary directory supplied by pytest.

    Returns:
        None. Asserts the exit codes and the requested addresses.

    Examples:
        The slide deck is checked at one of its lectures.
    """
    sites_path = tmp_path / "sites.json"
    sites_path.write_text('["cpi", "sva-dvc-3342a-slide-deck"]', encoding="utf-8")
    requested: list[str] = []

    def record(url: str) -> Reply:
        """Note the address, then answer as a working site does.

        Args:
            url: Requested address.

        Returns:
            The reply from a working site.

        Examples:
            record("https://palewi.re/docs/cpi/") returns status 200.
        """
        requested.append(url)
        return _healthy(url)

    assert main(SiteChecker(fetch=record), sites_path) == 0
    assert "https://palewi.re/docs/sva-dvc-3342a-slide-deck/lectures/social-science-in-a-hurry/" in requested
    assert main(SiteChecker(fetch=lambda url: Reply(0), attempts=1), sites_path) == 1
