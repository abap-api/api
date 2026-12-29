"""Keep of lib/ only the objects the sources reach, so the browser bundle stays small."""
from pathlib import Path
import re

words = lambda path: set(re.findall(r'[a-z0-9_/#]+', path.read_text(errors='ignore').lower()))
objects = {}
for path in Path('lib').rglob('*.*'):
    if path.is_file():
        objects.setdefault(path.name.split('.')[0].lower(), []).append(path)
keep, queue = set(), [path for path in Path('src').rglob('*.*') if path.is_file()]
while queue:
    for name in words(queue.pop()) & objects.keys() - keep:
        keep.add(name)
        queue += objects[name]
for name, paths in objects.items():
    if name not in keep and name != 'package':
        for path in paths:
            path.unlink()
print(f'Core library: kept {len(keep)} of {len(objects)} objects')
