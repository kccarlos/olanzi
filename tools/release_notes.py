#!/usr/bin/env python3
"""从 CHANGELOG.md 取出某个版本的说明，附安装方式，作为 GitHub Release 正文。

用法：tools/release_notes.py 0.1.2 [--changelog CHANGELOG.md]
找不到该版本或该节为空时退出码非零，发布流水线据此在签名前失败。
"""
from __future__ import annotations

import argparse
from pathlib import Path
import re
import sys

FOOTER = """
---

**Install:** `brew install --cask kccarlos/tap/olanzi-open`, or download
`Olanzi-Open-{version}-arm64.dmg` below (Apple silicon, macOS 14 or later).

**Update:** click **Update Now** in the menu bar panel, or run `brew upgrade --cask olanzi-open`.
"""


def section(text: str, version: str) -> str | None:
    lines = text.splitlines()
    heading = re.compile(r"^## \[" + re.escape(version) + r"\]")
    for start, line in enumerate(lines):
        if heading.match(line):
            end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")), len(lines))
            body = "\n".join(lines[start + 1:end]).strip()
            return body or None
    return None


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("version")
    parser.add_argument("--changelog", default=str(Path(__file__).resolve().parent.parent / "CHANGELOG.md"))
    args = parser.parse_args()
    body = section(Path(args.changelog).read_text(encoding="utf-8"), args.version)
    if body is None:
        print(f"CHANGELOG has no notes for {args.version}; add a '## [{args.version}]' section first.",
              file=sys.stderr)
        return 1
    print(body + "\n" + FOOTER.format(version=args.version))
    return 0


if __name__ == "__main__":
    sys.exit(main())
