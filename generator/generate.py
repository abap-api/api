"""Generate an installable ABAP API from the business declarations."""
import argparse
import sys
sys.dont_write_bytecode = True

import batch
import codec
import protocol
import session
from common import files, header
from model import load, SRC, check


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    types, methods, refs = load()
    objects = sorted({m.obj for m in methods})
    session.business(methods, objects, refs)
    batch.generate(methods, objects)
    codec.generate(types)
    protocol.generate(methods)
    for path in SRC.rglob('*.abap'):
        if path not in files and path.read_text().startswith(header):
            sys.exit(f'Review obsolete generated object and remove it with its XML: {path}')
    changed = [p for p, content in files.items() if not p.exists() or p.read_text() != content]
    if changed and args.check:
        sys.exit('Run python3 generator/generate.py. Stale files: ' + ', '.join(p.name for p in changed))
    for path in changed:
        if path.exists() and path.suffix == '.abap':
            check(path.read_text().startswith(header), f'Refusing to overwrite {path}')
    for path in changed:
        path.write_text(files[path])
    print(f'{len(objects)} interfaces, {len(methods)} methods, {len(files)//2} generated objects, {len(changed)} files updated')


if __name__ == '__main__':
    main()
