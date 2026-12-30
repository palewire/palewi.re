"""Check that every documentation site behind the reverse proxy is up.

The sites come from the Worker's master list, `workers/reverse-proxy/sites.json`.
"""

import json
import sys
import time
from collections.abc import Callable
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from email.message import Message
from pathlib import Path
from typing import IO
from urllib.error import HTTPError
from urllib.parse import urljoin
from urllib.request import HTTPRedirectHandler, Request, build_opener

SITES_PATH = Path(__file__).resolve().parents[1] / "workers/reverse-proxy/sites.json"
BASE_URL = "https://palewi.re"

# Sites that were already down when the check was added. Remove each once fixed.
KNOWN_DOWN = frozenset({"sva-dvc-3342a-slide-deck"})


@dataclass(frozen=True)
class Reply:
    """The parts of an HTTP response the check looks at.

    Args:
        status: HTTP status code, or 0 if no response arrived.
        location: The Location header, or an empty string.

    Examples:
        >>> Reply(status=302, location="/docs/cpi/").status
        302
    """

    status: int
    location: str = ""


class _KeepRedirects(HTTPRedirectHandler):
    """Report redirects to the caller instead of following them."""

    def redirect_request(
        self, req: Request, fp: IO[bytes], code: int, msg: str, headers: Message, newurl: str
    ) -> Request | None:
        """Decline to follow a redirect.

        Args:
            req: The original request.
            fp: The response body.
            code: The redirect status.
            msg: The status message.
            headers: The response headers.
            newurl: Where the redirect points.

        Returns:
            None, which makes urllib raise the redirect as an HTTPError.

        Examples:
            >>> _KeepRedirects().redirect_request(None, None, 302, "", Message(), "/") is None
            True
        """
        return None


def fetch(url: str) -> Reply:
    """Request a URL once without following redirects.

    Args:
        url: The address to request.

    Returns:
        The status and Location header. The status is 0 if the request failed.

    Examples:
        >>> fetch("https://palewi.re/docs/cpi/").status  # doctest: +SKIP
        200
    """
    request = Request(url, headers={"User-Agent": "docs-site-check"})
    try:
        with build_opener(_KeepRedirects).open(request, timeout=20) as response:
            return Reply(response.status, response.headers.get("Location", ""))
    except HTTPError as error:
        return Reply(error.code, error.headers.get("Location", ""))
    except OSError:
        return Reply(0)


@dataclass(frozen=True)
class SiteChecker:
    """Check documentation sites, retrying while a deployment spreads.

    Args:
        base_url: Scheme and host that serve the sites.
        fetch: Function that requests one URL.
        attempts: Tries per site before reporting a failure.
        wait_seconds: Pause between tries.

    Examples:
        >>> checker = SiteChecker(fetch=lambda url: Reply(500), attempts=1)
        >>> checker.problem("cpi")
        '/docs/cpi/: expected 200, received 500'
    """

    base_url: str = BASE_URL
    fetch: Callable[[str], Reply] = fetch
    attempts: int = 3
    wait_seconds: float = 5

    def _check_once(self, site: str) -> str:
        """Check one site's home page and its trailing-slash redirect.

        Args:
            site: Name of the site, as it appears after `/docs/`.

        Returns:
            A description of the problem, or an empty string if the site is fine.

        Examples:
            >>> SiteChecker(fetch=lambda url: Reply(404))._check_once("cpi")
            '/docs/cpi/: expected 200, received 404'
        """
        path = f"/docs/{site}"
        url = self.base_url.rstrip("/") + path
        page = self.fetch(url + "/")
        if page.status != 200:
            return f"{path}/: expected 200, received {page.status}"
        redirect = self.fetch(url)
        if redirect.status not in (301, 302) or urljoin(url, redirect.location) != url + "/":
            return f"{path}: expected a redirect to {path}/, received {redirect.status} {redirect.location}".rstrip()
        return ""

    def problem(self, site: str) -> str:
        """Check one site, trying again if it fails.

        Args:
            site: Name of the site, as it appears after `/docs/`.

        Returns:
            The last problem found, or an empty string if any try passed.

        Examples:
            >>> replies = lambda url: Reply(200) if url.endswith("/") else Reply(302, "/docs/cpi/")
            >>> SiteChecker(fetch=replies).problem("cpi")
            ''
        """
        for attempt in range(1, self.attempts + 1):
            problem = self._check_once(site)
            if not problem or attempt == self.attempts:
                break
            time.sleep(self.wait_seconds)
        return problem

    def problems(self, sites: list[str]) -> list[str]:
        """Check many sites at once.

        Args:
            sites: Names of the sites to check.

        Returns:
            One description for each site that failed, in the order given.

        Examples:
            >>> SiteChecker(fetch=lambda url: Reply(0), attempts=1).problems([])
            []
        """
        with ThreadPoolExecutor(max_workers=8) as pool:
            return [problem for problem in pool.map(self.problem, sites) if problem]


def main(checker: SiteChecker | None = None, sites_path: Path = SITES_PATH) -> int:
    """Check every site on the master list and print the failures.

    Args:
        checker: Checker to use. Defaults to one pointed at production.
        sites_path: JSON file holding the list of site names.

    Returns:
        0 if every site passed, otherwise 1.

    Examples:
        >>> main()  # doctest: +SKIP
        0
    """
    checker = checker or SiteChecker()
    sites = json.loads(sites_path.read_text(encoding="utf-8"))
    for site in sorted(KNOWN_DOWN.intersection(sites)):
        print(f"Skipped /docs/{site}/, which is known to be down.", file=sys.stderr)
    checked = [site for site in sites if site not in KNOWN_DOWN]
    problems = checker.problems(checked)
    for problem in problems:
        print(problem, file=sys.stderr)
    print(f"{len(checked) - len(problems)} of {len(checked)} documentation sites passed.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
