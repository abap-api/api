from common import emit, join
from model import SRC


def generate(methods, objects):
    records, members, links = [], [], []
    for m in methods:
        fields = []
        for p in m.params:
            fields.append(f'      iv_{p.name} TYPE zapi_if_types=>ty_{p.dtype},')
            if p.reference:
                fields.append(f'      io_{p.name} TYPE i,')
            elif p.optional:
                fields.append(f'      has_{p.name} TYPE abap_bool,')
        for field, t in m.outputs.items():
            fields.append(f'      out_{field} TYPE zapi_if_types=>ty_{t},')
        fields = fields or ['      unused TYPE abap_bool,']
        records.append(f'    BEGIN OF ty_{m.key},\n{join(fields)}\n    END OF ty_{m.key},')
        members.append(f'      {m.key} TYPE ty_{m.key},')
        links.append(f"      WHEN '{m.route}'.")
        for p in m.params:
            if not p.reference:
                continue
            path = 'op-' + m.key
            f = p.name
            producers = []
            for src in methods:
                if src.outputs.get(f) == p.dtype:
                    producers.append(f"""              WHEN '{src.route}'.
                IF resolve = abap_true.
                  {path}-iv_{f} = prior-{src.key}-out_{f}.
                ENDIF.""")
            links.append(f"""        IF {path}-io_{f} <> 0.
          IF {path}-io_{f} < 1 OR {path}-iv_{f} IS NOT INITIAL.
            RETURN.
          ENDIF.
          READ TABLE previous INDEX {path}-io_{f} INTO prior.
          IF sy-subrc <> 0.
            RETURN.
          ENDIF.
          CASE prior-kind.
{join(producers)}
            WHEN OTHERS.
              RETURN.
          ENDCASE.
        ELSEIF {path}-iv_{f} IS INITIAL.
          RETURN.
        ENDIF.""")
        links.append('        CLEAR error.')
    emit('business', 'zapi_if_batch', f'''INTERFACE zapi_if_batch PUBLIC.
  TYPES:
{join(records)}
    BEGIN OF ty_operation,
      kind TYPE string,
{join(members)}
    END OF ty_operation,
    ty_operations TYPE STANDARD TABLE OF ty_operation WITH DEFAULT KEY.
  "! Return one ordered reply per operation on success, otherwise an error.
  METHODS execute
    IMPORTING it_operations TYPE ty_operations
    EXPORTING et_replies TYPE ty_operations ev_error TYPE string.
ENDINTERFACE.''')
    emit('business', 'zapi_cl_links', f"""CLASS zapi_cl_links DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS validate
      IMPORTING previous TYPE zapi_if_batch=>ty_operations resolve TYPE abap_bool
      EXPORTING error TYPE string
      CHANGING op TYPE zapi_if_batch=>ty_operation.
ENDCLASS.

CLASS zapi_cl_links IMPLEMENTATION.
  METHOD validate.
    DATA prior TYPE zapi_if_batch=>ty_operation.
    error = 'Unknown operation or invalid result reference'.
    CASE op-kind.
{join(links)}
    ENDCASE.
  ENDMETHOD.
ENDCLASS.""")
    mock(methods, objects)


def mock(methods, objects):
    available = [o for o in objects if (SRC / 'mock' / f'zapi_cl_mock_{o}.clas.abap').exists()]
    def each(fmt):
        return join([fmt.format(o=o) for o in available])
    cases = []
    for m in methods:
        cases.append(f"        WHEN '{m.route}'.")
        if m.obj in available:
            cases.append(f'          {m.obj}->{m.name}( CHANGING op = op-{m.key} error = ev_error ).')
        else:
            cases.append(f"          ev_error = 'No mock installed for {m.obj}'.")
    emit('mock', 'zapi_cl_mock_batch', f'''CLASS zapi_cl_mock_batch DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_batch.
    METHODS constructor.
{each("    DATA {o} TYPE REF TO zapi_cl_mock_{o} READ-ONLY.")}
ENDCLASS.

CLASS zapi_cl_mock_batch IMPLEMENTATION.
  METHOD constructor.
{each("    CREATE OBJECT {o}.")}
  ENDMETHOD.

  METHOD zapi_if_batch~execute.
    DATA op TYPE zapi_if_batch=>ty_operation.
    DATA publish TYPE abap_bool.
    CLEAR: et_replies, ev_error.
{each("    {o}->begin( ).")}
    LOOP AT it_operations INTO op.
      zapi_cl_links=>validate( EXPORTING previous = et_replies resolve = abap_true
                               IMPORTING error = ev_error CHANGING op = op ).
      IF ev_error IS NOT INITIAL.
        EXIT.
      ENDIF.
      CASE op-kind.
{join(cases)}
      ENDCASE.
      IF ev_error IS NOT INITIAL.
        EXIT.
      ENDIF.
      APPEND op TO et_replies.
    ENDLOOP.
    IF ev_error IS INITIAL.
      publish = abap_true.
    ELSE.
      CLEAR et_replies.
    ENDIF.
{each("    {o}->finish( publish ).")}
  ENDMETHOD.
ENDCLASS.''')
