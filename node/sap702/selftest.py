"""Verify the guards against isolated mutations of a small, known-good fixture."""
from pathlib import Path
import shutil
import subprocess
import tempfile

lint = str(Path('../node_modules/.bin/abaplint').resolve())
contracts = str(Path('../sap702/contracts.mjs').resolve())
fixture = """REPORT zci_check_702.
DATA hu_key TYPE exidv.
DATA proposal TYPE bapihuhdrproposal.
DATA item TYPE bapihuitmproposal.
DATA messages TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.
DATA qty TYPE p LENGTH 13 DECIMALS 3.
SELECT SUM( labst ) FROM mard INTO qty.
item-pack_qty = qty.
CALL FUNCTION 'BAPI_HU_CREATE'
  EXPORTING headerproposal = proposal
  IMPORTING hukey = hu_key
  TABLES return = messages.
CALL FUNCTION 'BAPI_HU_PACK'
  EXPORTING hukey = hu_key itemproposal = item
  TABLES return = messages.
"""


def verify(before='', after='', phase='contracts', expected=None):
    with tempfile.TemporaryDirectory(prefix='run-invalid-', dir='.') as tmp:
        root = Path(tmp).resolve()
        (root / 'src').mkdir()
        shutil.copy('abaplint.json', root)
        (root / 'deps').symlink_to(Path('deps').resolve(), target_is_directory=True)
        if expected and fixture.count(before) != 1:
            raise RuntimeError(f'Update mutation anchor: {before}')
        (root / 'src/zci_check_702.prog.abap').write_text(fixture.replace(before, after))
        command = {'contracts': ['node', contracts], 'syntax': [lint]}[phase]
        result = subprocess.run(command, cwd=root, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if not expected:
            if result.returncode:
                raise RuntimeError(result.stdout)
        elif not result.returncode or expected.lower() not in result.stdout.lower():
            raise RuntimeError(f'Expected {expected} for {after}:\n{result.stdout[-1400:]}')
        else:
            print(f'Rejected mutation: {before} ({expected})')


verify()
verify(phase='syntax')
verify('BAPI_HU_PACK', 'BAPI_HU_PAK', 'contracts', 'unreviewed function')
verify('itemproposal = item', 'itemproposl = item', 'contracts', 'invalid EXPORTING ITEMPROPOSL')
verify('IMPORTING hukey = hu_key', '', 'contracts', 'missing HUKEY')
verify('IMPORTING hukey = hu_key', 'hukey = hu_key', 'contracts', 'invalid EXPORTING HUKEY')
verify('SUM( labst )', 'SUM( labzz )', 'contracts', 'MARD-LABZZ')
verify('item-pack_qty =', 'item-pack_qtt =', 'syntax', 'pack_qtt')
verify('headerproposal = proposal', 'headerproposal = hu_key', 'contracts', 'expected BAPIHUHDRPROPOSAL')
verify('DATA qty TYPE p LENGTH 13 DECIMALS 3.', 'DATA(qty) = 0.', 'syntax', 'downport')
verify('DATA hu_key TYPE exidv.', 'DATA hu_key TYPE exidv. "' + 'x'*256, 'syntax', 'line_length')
