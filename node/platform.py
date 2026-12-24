"""Supply SAP-only symbols in disposable checkouts, never in the release tree."""
from pathlib import Path
import sys

if not Path('src').is_dir() or not Path.cwd().name.startswith('run-'):
    sys.exit('Only run in a disposable build directory')
if sys.argv[1] == 'lint':
    # Only the handler entry points. Referenced SAP objects remain external.
    for name, params in [
        ('if_http_extension', 'server TYPE REF TO if_http_server'),
        ('if_http_service_extension', 'request TYPE REF TO if_web_http_request response TYPE REF TO if_web_http_response')]:
        Path('src', name+'.intf.abap').write_text(
            f'INTERFACE {name} PUBLIC.\n  METHODS handle_request IMPORTING {params}.\nENDINTERFACE.\n')
elif sys.argv[1] == 'node':
    for name in ['if_http_extension', 'if_http_service_extension']:
        Path('src', name+'.intf.abap').unlink(missing_ok=True)
    for area in ('technical', 'embedded', 'server'):
        for variant in ('standard', 'cloud'):
            folder = Path('src', area, variant)
            if folder.exists():
                folder.rename(Path(area+'-'+variant))
    for name, intf, method, params in [
        ('zapi_cl_destination','zapi_if_transport','post','iv_name TYPE string'),
        ('zapi_cl_embedded','zapi_if_batch','execute','')]:
        decl = f'METHODS constructor IMPORTING {params}.' if params else ''
        init = 'METHOD constructor.\n  ENDMETHOD.' if params else ''
        Path('src',name+'.clas.abap').write_text(f"""CLASS {name} DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES {intf}.
    {decl}
ENDCLASS.
CLASS {name} IMPLEMENTATION.
  {init}
  METHOD {intf}~{method}.
    ev_error = 'SAP runtime unavailable in Node'.
  ENDMETHOD.
ENDCLASS.
""")
