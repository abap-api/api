"""Generate typed, symmetric wire codecs for elementary and composite values."""
from common import emit, join


def generate(types):
    decl, impl = [], []
    for t, (kind, spec) in types.items():
        decl.append(f'''    CLASS-METHODS write_{t} IMPORTING val TYPE zapi_if_types=>ty_{t} RETURNING VALUE(json) TYPE string.
    CLASS-METHODS read_{t} IMPORTING wire TYPE REF TO zapi_cl_wire RETURNING VALUE(val) TYPE zapi_if_types=>ty_{t}.''')
        if kind == 'struct':
            enc = ["    json = '{'."]
            dec = ["    wire->expect( '{' )."]
            for i, (f, part) in enumerate(spec):
                literal = (',' if i else '') + '"' + f + '":'
                enc.append(f"    json = json && '{literal}' && write_{part}( val-{f} ).")
                dec.append(f"    wire->expect( '{literal}' ).\n    val-{f} = read_{part}( wire ).")
            enc.append("    json = json && '}'.")
            dec.append("    wire->expect( '}' ).")
            write, read = join(enc), join(dec)
        elif kind == 'table':
            write = f"""    DATA row TYPE zapi_if_types=>ty_{spec}.
    json = '['.
    LOOP AT val INTO row.
      IF sy-tabix > 1.
        json = json && ','.
      ENDIF.
      json = json && write_{spec}( row ).
    ENDLOOP.
    json = json && ']'."""
            read = f"""    DATA row TYPE zapi_if_types=>ty_{spec}.
    wire->expect( '[' ).
    IF wire->take( ']' ) = abap_true.
      RETURN.
    ENDIF.
    WHILE wire->failed = abap_false.
      row = read_{spec}( wire ).
      APPEND row TO val.
      IF wire->take( ',' ) = abap_false.
        EXIT.
      ENDIF.
    ENDWHILE.
    wire->expect( ']' )."""
        elif kind in ('packed', 'i'):
            digits, scale = spec if kind == 'packed' else (10, 0)
            write = '    json = zapi_cl_wire=>quote( |{ val NUMBER = RAW }| ).'
            read = f'''    DATA raw TYPE string.
    raw = wire->text( {digits+scale+2} ).
    IF zapi_cl_wire=>valid_number( input = raw digits = {digits} scale = {scale} ) = abap_false.
      wire->reject( ).
      RETURN.
    ENDIF.
    val = raw.'''
        elif kind == 'abap_bool':
            write = """    IF val = abap_true.
      json = 'true'.
    ELSE.
      json = 'false'.
    ENDIF."""
            read = """    IF wire->take( 'true' ) = abap_true.
      val = abap_true.
    ELSE.
      wire->expect( 'false' ).
    ENDIF."""
        else:
            write = '    json = zapi_cl_wire=>quote( |{ val }| ).'
            read = f'    val = wire->text( {spec or 1048576} ).'
        impl.append(f'''  METHOD write_{t}.
{write}
  ENDMETHOD.

  METHOD read_{t}.
{read}
  ENDMETHOD.''')
    emit('business', 'zapi_cl_codec', f'''CLASS zapi_cl_codec DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
{join(decl)}
ENDCLASS.

CLASS zapi_cl_codec IMPLEMENTATION.
{join(impl)}
ENDCLASS.''')
