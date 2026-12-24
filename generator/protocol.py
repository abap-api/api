"""Client and dispatcher share the same ordered field traversal."""
from common import emit, join, template


def generate(methods):
    encode, decode, read, write = [], [], [], []
    for m in methods:
        case = f"        WHEN '{m.route}'."
        for section in (encode, decode, read, write):
            section.append(case)
        path = 'op-' + m.key
        if not m.params:
            encode.append('          CLEAR method_name.')
            decode.append('          CLEAR method_name.')
        for p in m.params:
            f = p.name
            arg = f'{path}-iv_{f}'
            index = f'{path}-io_{f}'
            label = f''',"iv_{f}":'''
            if p.reference:
                encode.append(f"""          IF {index} > 0.
            body = body && ',"io_{f}":{{"operation":"' && |{{ {index} }}| && '","field":"{f}"}}'.
          ELSE.""")
                decode.append(f"""          IF wire->take( ',"io_{f}":{{"operation":' ) = abap_true.
            raw = wire->text( 4 ).
            IF raw IS INITIAL OR raw CN '0123456789' OR raw(1) = '0'.
              RETURN.
            ENDIF.
            {index} = raw.
            wire->expect( ',"field":"{f}"}}' ).
          ELSE.""")
            elif p.optional:
                encode.append(f'          IF {path}-has_{f} = abap_true.')
                decode.append(f"""          IF wire->take( '{label}' ) = abap_true.
            {path}-has_{f} = abap_true.""")
            indent = ' ' * (12 if p.optional else 10)
            encode.append(f"{indent}body = body && '{label}' && zapi_cl_codec=>write_{p.dtype}( {arg} ).")
            if not p.optional or p.reference:
                decode.append(f"{indent}wire->expect( '{label}' ).")
            decode.append(f'{indent}{arg} = zapi_cl_codec=>read_{p.dtype}( wire ).')
            if p.optional:
                encode.append('          ENDIF.')
                decode.append('          ENDIF.')
        read.append("          wire->expect( '{' ).")
        write.append("          response = response && '{'.")
        for i, (f, t) in enumerate(m.outputs.items()):
            prefix = (',' if i else '') + '"' + f + '":'
            read.append(f"""          wire->expect( '{prefix}' ).
          {path}-out_{f} = zapi_cl_codec=>read_{t}( wire ).""")
            write.append(f"          response = response && '{prefix}' && zapi_cl_codec=>write_{t}( {path}-out_{f} ).")
        read.append("          wire->expect( '}' ).")
        write.append("          response = response && '}'.")
    emit('remote', 'zapi_cl_remote', template('client', ENCODE=join(encode), READ=join(read)))
    emit('server/common', 'zapi_cl_dispatch', template('server', DECODE=join(decode), WRITE=join(write)))
