"""Write the palewire/palewire profile README from the code catalog."""

import argparse
from pathlib import Path

from coltrane.content_loaders import group_code, load_code

MARKER = "## Table of contents"


def build_readme(current: str) -> str:
    """Build a new README from the code catalog.

    Args:
        current: The current README. Text above the table of contents is kept.

    Returns:
        The new README as Markdown. Example: build_readme("## Hello.") starts with "## Hello.".
    """
    categories = group_code(load_code())
    lines = [current.split(MARKER)[0].rstrip(), "", MARKER, ""]
    lines += [f"+ [{category.title}](#{category.slug})" for category in categories]
    for category in categories:
        lines += ["", f"## {category.title}", "", "repo | description", ":----------- | :------------"]
        for project in category.object_list:
            description = project.description.replace("|", "\\|")
            lines.append(f"[{project.title}]({project.url}) | {description}")
    return "\n".join(lines) + "\n"


def main() -> None:
    """Read the current README and write the new one.

    Example:
        python -m scripts.build_profile_readme current.md new.md
    """
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("current", type=Path, help="the current profile README")
    parser.add_argument("output", type=Path, help="where to write the new README")
    args = parser.parse_args()
    args.output.write_text(build_readme(args.current.read_text(encoding="utf-8")), encoding="utf-8")


if __name__ == "__main__":
    main()
