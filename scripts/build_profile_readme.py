"""Write the palewire/palewire profile README from the code catalog."""

import argparse
from pathlib import Path

from coltrane.content_loaders import load_code

MARKERS = ("## Table of contents", "## Code")


def build_readme(current: str) -> str:
    """Build a new README from the code catalog.

    Args:
        current: The current README. Text above the code list is kept.

    Returns:
        The new README as Markdown. Example: build_readme("## Hello.") starts with "## Hello.".
    """
    intro = current
    for marker in MARKERS:
        intro = intro.split(marker)[0]
    lines = [intro.rstrip(), "", "## Code", "", "Project | Description | Type", ":------ | :---------- | :---"]
    for project in load_code():
        description = project.description.replace("|", "\\|")
        lines.append(f"[{project.title}]({project.url}) | {description} | {project.type}")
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
