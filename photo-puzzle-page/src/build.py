#!/usr/bin/env python3
"""Builds photo-to-puzzle-page.html: the maker page with the puzzle-page template tucked inside it."""
from pathlib import Path
here = Path(__file__).parent
page = (here / "puzzle-page.html").read_text()
shell = (here / "maker-shell.html").read_text()
assert page.count("__CFG__") == 1 and shell.count("__TEMPLATE__") == 1
out = shell.replace("__TEMPLATE__", page.replace("</script>", "<\\/script>"))
(here.parent / "photo-to-puzzle-page.html").write_text(out)
print("built", len(out), "bytes")
