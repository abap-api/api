"""Supply SAP-only symbols in disposable checkouts, never in the release tree."""
from pathlib import Path
import re
import sys

if not Path('src').is_dir() or not Path.cwd().name.startswith('run-'):
    sys.exit('Only run in a disposable build directory')
if sys.argv[1] == 'node':
    # Node has no SAP system. The classes that need one move out of the source tree;
    # an implementation of a business interface is replaced by one that says so.
    Path('platform').mkdir()
    for folder in [p for p in Path('src').rglob('*') if p.is_dir() and p.name in ('standard', 'cloud')]:
        for path in sorted(folder.iterdir()):
            name = path.name.split('.')[0]
            if name == 'zapi_cl_unicode':
                path.rename(folder.parent / path.name)
                continue
            path.rename(Path('platform', path.name))
            if not path.name.endswith('_embedded.clas.abap'):
                continue
            intf = re.search(r'INTERFACES (\w+)', Path('platform', path.name).read_text())[1]
            source = next(Path('src').rglob(intf + '.intf.abap')).read_text()
            methods = ''.join(f"""  METHOD {intf}~{method}.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        iv_text = 'No SAP system in Node'.
  ENDMETHOD.
""" for method in re.findall(r'^\s*METHODS (\w+)', source, re.M))
            (folder.parent / path.name).write_text(f"""CLASS {name} DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES {intf}.
ENDCLASS.

CLASS {name} IMPLEMENTATION.
{methods}ENDCLASS.
""")
        folder.rmdir()
