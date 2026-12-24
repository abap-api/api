"""Write the reviewed ECC subset into the disposable dependency tree only."""
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

contract = json.loads(Path(__file__).with_name('contract.json').read_text())
deps = Path('deps/src')
if not deps.is_dir() or not Path.cwd().name.startswith('run-'):
    sys.exit('Expected an isolated run directory containing deps/src')


def fields(parent, **values):
    for key, value in values.items():
        ET.SubElement(parent, key).text = str(value)


def document(name, kind):
    filename = f'{name.lower()}.{kind}.xml'
    matches = list(deps.rglob(filename))
    # open-abap-core models 40-character materials. ECC 7.02 uses 18.
    if matches and (name != 'MATNR' or len(matches) != 1):
        sys.exit(f'Conflicting definition of {name} in pinned dependencies')
    target = matches[0] if matches else deps / filename
    root = ET.Element('abapGit', version='v1.0.0')
    abap = ET.SubElement(root, 'asx:abap', {'xmlns:asx': 'http://www.sap.com/abapxml', 'version': '1.0'})
    return root, ET.SubElement(abap, 'asx:values'), target


for name, length in contract['elements'].items():
    root, values, target = document(name, 'dtel')
    fields(ET.SubElement(values, 'DD04V'), ROLLNAME=name, DATATYPE='CHAR', LENG=f'{length:06d}')
    ET.ElementTree(root).write(target, encoding='utf-8', xml_declaration=True)

for section, category in [('tables', 'TRANSP'), ('structures', 'INTTAB')]:
    for name, components in contract[section].items():
        root, values, target = document(name, 'tabl')
        fields(ET.SubElement(values, 'DD02V'), TABNAME=name, TABCLASS=category)
        rows = ET.SubElement(values, 'DD03P_TABLE')
        for field, spec in components.items():
            row = ET.SubElement(rows, 'DD03P')
            fields(row, FIELDNAME=field)
            if spec in contract['elements']:
                fields(row, ROLLNAME=spec, COMPTYPE='E')
            else:
                datatype, length, *scale = spec.split()
                fields(row, DATATYPE=datatype, LENG=length.zfill(6), DECIMALS=(scale or ['0'])[0].zfill(6))
        ET.ElementTree(root).write(target, encoding='utf-8', xml_declaration=True)
