"""Install an independent fixture in the isolated test tree, never in the release."""
from pathlib import Path
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
src = Path('src')
shutil.copytree('../../generator', 'generator')
sys.path.insert(0, 'generator')
from common import metadata

def add(area, name, body):
    base = src / area / (name + ('.intf' if '_if_' in name else '.clas'))
    Path(str(base) + '.abap').write_text(body)
    Path(str(base) + '.xml').write_text(metadata(name))


add('business', 'zapi_if_probe', '''"! @business
INTERFACE zapi_if_probe PUBLIC.
  "! @result rows TYPE zapi_if_types=>ty_stocks
  "! @result plant TYPE zapi_if_types=>ty_werks
  METHODS read
    IMPORTING VALUE(iv_rows) TYPE zapi_if_types=>ty_stocks
    RETURNING VALUE(result) TYPE REF TO zapi_cl_probe_result.
  METHODS verify
    IMPORTING VALUE(iv_plant) TYPE zapi_if_types=>ty_werks OPTIONAL
              io_plant TYPE REF TO zapi_if_ref_plant OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
ENDINTERFACE.
''')
add('mock', 'zapi_cl_mock_probe', '''CLASS zapi_cl_mock_probe DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS begin.
    METHODS finish IMPORTING publish TYPE abap_bool.
    METHODS read CHANGING op TYPE zapi_if_batch=>ty_probe_read error TYPE string.
    METHODS verify CHANGING op TYPE zapi_if_batch=>ty_probe_verify error TYPE string.
ENDCLASS.
CLASS zapi_cl_mock_probe IMPLEMENTATION.
  METHOD begin.
  ENDMETHOD.
  METHOD finish.
  ENDMETHOD.
  METHOD read.
    DATA row TYPE zapi_if_types=>ty_stock.
    op-out_rows = op-iv_rows.
    READ TABLE op-iv_rows INDEX 1 INTO row.
    op-out_plant = row-werks.
  ENDMETHOD.
  METHOD verify.
    IF op-iv_plant <> '3333'.
      error = 'Wrong reference'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
''')
with (src/'business/zapi_cl_session.clas.testclasses.abap').open('a') as f:
    f.write("""
CLASS ltcl_extension DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS generated FOR TESTING.
ENDCLASS.
CLASS ltcl_extension IMPLEMENTATION.
  METHOD generated.
    DATA row TYPE zapi_if_types=>ty_stock.
    DATA rows TYPE zapi_if_types=>ty_stocks.
    DATA transport TYPE REF TO zapi_cl_hu_loopback.
    DATA api TYPE REF TO zapi_if_business.
    DATA response TYPE REF TO zapi_cl_probe_result.
    DATA outcome TYPE REF TO zapi_cl_result.
    row-werks = '3333'.
    row-quantity = 9.
    APPEND row TO rows.
    CREATE OBJECT transport.
    api = zapi_cl_business=>remote( transport ).
    api->begin( ).
    response = api->probe( )->read( iv_rows = rows ).
    api->probe( )->verify( io_plant = response->ref_plant( ) ).
    outcome = api->commit( ).
    ASSERT outcome->is_error = abap_false.
    ASSERT response->plant = '3333'.
    ASSERT lines( response->rows ) = 1.
  ENDMETHOD.
ENDCLASS.
""")
generate = [sys.executable, 'generator/generate.py']
subprocess.run(generate, check=True)
subprocess.run(generate + ['--check'], check=True)
