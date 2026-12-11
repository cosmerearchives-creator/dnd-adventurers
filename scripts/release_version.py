#!/usr/bin/env python3
"""Read Android release identity from Gradle, never duplicate it in the CI workflow."""
import argparse
import re
from pathlib import Path


def release_identity(project_root: Path):
    gradle = (project_root / "app" / "build.gradle").read_text(encoding="utf-8")
    code = re.search(r"(?m)^\s*versionCode\s+(\d+)\s*$", gradle)
    name = re.search(r"(?m)^\s*versionName\s+['\"]([0-9]+(?:\.[0-9]+)+)['\"]\s*$", gradle)
    if not code or not name:
        raise ValueError("Cannot determine Android versionCode and versionName")
    return int(code.group(1)), name.group(1)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--github-env", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    code, name = release_identity(root)
    values = f"VERSION_CODE={code}\nVERSION_NAME={name}\nRELEASE_TAG=v{name}\n"
    if args.github_env:
        with args.github_env.open("a", encoding="utf-8") as stream:
            stream.write(values)
    print(values, end="")


if __name__ == "__main__":
    main()
