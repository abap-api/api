"""Small, strict declaration grammar for explicitly published ABAP interfaces."""
from dataclasses import dataclass
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'src'
BUS = SRC / 'business'


def check(ok, msg):
    if not ok:
        raise ValueError(msg)


def unique(names):
    seen = set()
    for name in names:
        check(re.fullmatch('[a-z][a-z0-9_]{0,29}', name), f'Invalid ABAP identifier: {name}')
        check(name not in seen, f'Duplicate identifier: {name}')
        seen.add(name)


@dataclass
class Parameter:
    name: str
    dtype: str
    optional: bool
    reference: bool = False


@dataclass
class Method:
    obj: str
    name: str
    params: list
    outputs: dict
    result: str

    @property
    def key(self):
        return self.obj + '_' + self.name

    @property
    def route(self):
        return self.obj + '.' + self.name


def parse_types():
    text = (BUS / 'zapi_if_types.intf.abap').read_text().lower()
    text = ' '.join(re.sub(r'".*', '', text).split())
    types = {}
    for decl in text.split('.')[1:-2]:
        decl = decl.strip()
        m = re.fullmatch(r'types: begin of ty_(\w+), (.+), end of ty_\1', decl)
        if m:
            name = m[1]
            fields = []
            for part in m[2].split(', '):
                f = re.fullmatch(r'(\w+) type ty_(\w+)', part)
                check(f and f[2] in types, f'Invalid component: {part}')
                fields.append(f.groups())
            unique(k for k, _ in fields)
            spec = ('struct', fields)
        else:
            m = re.fullmatch(r'types ty_(\w+) type (.+)', decl)
            check(m, f'Unsupported type declaration: {decl}')
            name, kind = m.groups()
            table = re.fullmatch(r'standard table of ty_(\w+) with default key', kind)
            packed = re.fullmatch(r'p length (\d+) decimals (\d+)', kind)
            if table and table[1] in types:
                spec = ('table', table[1])
            elif packed:
                length, scale = map(int, packed.groups())
                check(0 <= scale < 2 * length - 1 and length <= 16, decl)
                spec = ('packed', (2 * length - 1 - scale, scale))
            elif re.fullmatch(r'c length \d+', kind):
                spec = ('char', int(kind.split()[-1]))
            elif kind in ('string', 'i', 'abap_bool'):
                spec = (kind, None)
            else:
                raise ValueError(decl)
        check(name not in types, name)
        unique(['write_' + name])
        types[name] = spec
    return types


def parse_interface(path, types):
    source = path.read_text().lower()
    if not re.search(r'(?m)^\s*"!\s*@business\s*$', source):
        return []
    obj = path.name.split('.')[0][len('zapi_if_'):]
    unique([obj, 'begin', 'commit', 'rollback'])
    doc, code, methods = [], '', []
    for line in source.splitlines():
        if line.strip().startswith('"!'):
            if '@result' in line:
                doc.append(line.split('@result', 1)[1].strip())
            continue
        code += ' ' + line.split('"', 1)[0].strip()
        if not code.endswith('.'):
            continue
        stmt, code = ' '.join(code[:-1].split()), ''
        if stmt in ('interface zapi_if_' + obj + ' public', 'endinterface'):
            continue
        m = re.fullmatch(r'methods (\w+)(?: importing (.+))? returning value\(result\) type ref to (zapi_cl_\w+)', stmt)
        check(m, f'{path.name}: unsupported declaration {stmt}')
        name, rest, result = m.groups()
        outputs = {}
        for spec in doc:
            out = re.fullmatch(r'(\w+) type zapi_if_types=>ty_(\w+)', spec)
            check(out and out[2] in types and out[1] not in outputs, spec)
            outputs[out[1]] = out[2]
        doc = []
        check(bool(outputs) == (result != 'zapi_cl_result'), f'{name}: declare @result fields or use zapi_cl_result')
        unique([*outputs, 'pending', 'message', 'is_error'])
        args, refs = {}, set()
        while rest:
            a = re.match(r'(?:value\(iv_(\w+)\) type zapi_if_types=>ty_(\w+)|io_(\w+) type ref to zapi_if_ref_(\w+))( optional)?(?: |$)', rest)
            check(a, f'{name}: unsupported parameter {rest}')
            if a[1]:
                check(a[2] in types and a[1] not in args, a[0])
                args[a[1]] = Parameter(a[1], a[2], bool(a[5]))
            else:
                check(a[3] == a[4] and a[5] and a[3] not in refs, a[0])
                refs.add(a[3])
            rest = rest[a.end():]
        for ref in refs:
            check(ref in args and args[ref].optional, f'Missing optional iv_{ref}')
            args[ref].reference = True
        methods.append(Method(obj, name, list(args.values()), outputs, result))
    check(methods and not code.strip() and not doc, path.name)
    return methods


def load():
    types = parse_types()
    methods = [m for p in sorted(BUS.glob('zapi_if_*.intf.abap')) for m in parse_interface(p, types)]
    check(methods, 'No @business interfaces')
    unique('ty_' + m.key for m in methods)
    unique(m.result for m in methods if m.outputs)
    refs = {}
    for m in methods:
        unique(['iv_' + a.name for a in m.params] + ['out_' + k for k in m.outputs])
        for a in m.params:
            if a.reference:
                check(refs.setdefault(a.name, a.dtype) == a.dtype, a.name)
    for k, t in refs.items():
        check(any(m.outputs.get(k) == t for m in methods), f'No producer for {k} ({t})')
    return types, methods, refs
