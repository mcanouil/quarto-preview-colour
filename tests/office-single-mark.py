# /// script
# requires-python = ">=3.13"
# dependencies = []
# ///
"""Check that Word and PowerPoint output has one mark for each colour.

A multi-token colour in plain text, such as `rgba(0, 0, 255, 0.25)`, is
rewritten by the `Inlines` pass. The `Str` pass must not match the result a
second time. The check renders each colour form to docx and pptx, then counts
the glyph in the document XML.

Run from the repository root:

    uv run tests/office-single-mark.py
"""

import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GLYPH = "●"

FIXTURE = """---
title: "Single mark"
preview-colour:
  text: true
filters:
  - preview-colour
---

Text rgba(0, 0, 255, 0.25) end.

Text rgb(255, 0, 0) end.

Text rgb(255,0,0) end.

Text hsl(120, 100%, 50%) end.

Text #0000FF end.

Code `rgba(0, 0, 255, 0.25)` end.
"""

EXPECTED = 6
PARTS = {"docx": r"word/document\.xml", "pptx": r"ppt/slides/slide\d+\.xml"}


def main() -> int:
    failures = 0
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        shutil.copytree(ROOT / "_extensions", work / "_extensions")
        (work / "t.qmd").write_text(FIXTURE)
        for fmt, part in PARTS.items():
            subprocess.run(
                ["quarto", "render", "t.qmd", "--to", fmt, "--quiet"],
                cwd=work,
                check=True,
            )
            with zipfile.ZipFile(work / f"t.{fmt}") as archive:
                xml = "".join(
                    archive.read(name).decode("utf-8")
                    for name in archive.namelist()
                    if re.fullmatch(part, name)
                )
            count = len(re.findall(GLYPH, xml))
            status = "ok" if count == EXPECTED else "FAIL"
            print(f"{status}: {fmt} has {count} marks, expected {EXPECTED}")
            if count != EXPECTED:
                failures += 1
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
