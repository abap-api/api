"""Validate the actual files selected for one installation branch."""
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

root = Path(sys.argv[1])
target = sys.argv[2]
src = root / "src"
required = {"", "technical", "technical/common", "business", "embedded",
            "server", "server/common", "remote", "mock"}
required.update(f"{area}/{target}" for area in ("technical", "embedded", "server"))
for package in sorted(required):
    if not (src / package / "package.devc.xml").is_file():
        sys.exit(f"Missing package {package}")
for path in src.rglob("*"):
    if ({"standard", "cloud"} - {target}).intersection(path.relative_to(src).parts):
        sys.exit(f"Wrong platform in {path}")
for path in [root / ".abapgit.xml", *src.rglob("*.xml")]:
    ET.parse(path)
