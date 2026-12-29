"""Validate the files selected for one installation branch."""
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

root = Path(sys.argv[1])
target = sys.argv[2]
other = ({"standard", "cloud"} - {target}).pop()
src = root / "src"
for folder in [src, *[p for p in src.rglob("*") if p.is_dir()]]:
    if other in folder.relative_to(src).parts:
        sys.exit(f"Wrong platform in {folder}")
    if not (folder / "package.devc.xml").is_file():
        sys.exit(f"Missing package of {folder}")
names = {}
for path in src.rglob("*.abap"):
    name = path.name.split(".")[0]
    if not path.with_name(f"{name}.{path.name.split('.')[1]}.xml").is_file():
        sys.exit(f"Missing abapGit metadata of {path}")
for path in src.rglob("*.xml"):
    key = ".".join(path.name.split(".")[:2])
    if key != "package.devc" and names.setdefault(key, path) != path:
        sys.exit(f"{key} exists twice: {names[key]} and {path}")
for path in [root / ".abapgit.xml", *src.rglob("*.xml")]:
    ET.parse(path)
