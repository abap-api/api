from common import emit, join, template


def business(methods, objects, refs):
    access = [f'  METHODS {o} RETURNING VALUE(result) TYPE REF TO zapi_if_{o}.' for o in objects]
    emit('business', 'zapi_if_business', f'''INTERFACE zapi_if_business PUBLIC.
{join(access)}
  METHODS begin RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
  METHODS commit RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
  METHODS rollback.
ENDINTERFACE.''')
    emit('business', 'zapi_cl_business', template('factory'))
    for field in refs:
        emit('business', 'zapi_if_ref_' + field, f'INTERFACE zapi_if_ref_{field} PUBLIC.\nENDINTERFACE.')
    for m in methods:
        if not m.outputs:
            continue
        decl, impl = [], []
        for field, t in m.outputs.items():
            decl.append(f'    DATA {field} TYPE zapi_if_types=>ty_{t} READ-ONLY.')
            if refs.get(field) == t:
                decl.append(f'    INTERFACES zapi_if_ref_{field}.')
                decl.append(f'    METHODS ref_{field} RETURNING VALUE(result) TYPE REF TO zapi_if_ref_{field}.')
                impl.append(f'  METHOD ref_{field}.\n    result = me.\n  ENDMETHOD.')
        emit('business', m.result, f'''CLASS {m.result} DEFINITION PUBLIC INHERITING FROM zapi_cl_result
  FINAL CREATE PRIVATE GLOBAL FRIENDS zapi_cl_session.
  PUBLIC SECTION.
{join(decl)}
ENDCLASS.

CLASS {m.result} IMPLEMENTATION.
{join(impl)}
ENDCLASS.''')
    session(methods, objects, refs)


def session(methods, objects, refs):
    interfaces, handles, code, finish = [], [], [], []
    for o in objects:
        interfaces.append(f'    INTERFACES zapi_if_{o}.')
        code.append(f'  METHOD zapi_if_business~{o}.\n    result = me.\n  ENDMETHOD.\n')
    for field in refs:
        handles.append(f'        r_{field} TYPE REF TO zapi_if_ref_{field},')
    for m in methods:
        k = m.key
        code.append(f'''  METHOD zapi_if_{m.obj}~{m.name}.
    DATA op TYPE zapi_if_batch=>ty_operation.
    DATA handle TYPE ty_handle.
    DATA previous TYPE ty_handle.
    CREATE OBJECT result.
    handle-outcome = result.
    op-kind = '{m.route}'.''')
        if m.outputs:
            handles.append(f'        {k} TYPE REF TO {m.result},')
            code.append(f'    handle-{k} = result.')
            finish.append(f"          WHEN '{m.route}'.")
            for f, dtype in m.outputs.items():
                if refs.get(f) == dtype:
                    code.append(f'    handle-r_{f} = result.')
                finish.append(f'            handle-{k}->{f} = reply-{k}-out_{f}.')
        for p in m.params:
            f = p.name
            if p.reference:
                code.append(f"""    IF iv_{f} IS SUPPLIED AND io_{f} IS NOT SUPPLIED AND iv_{f} IS NOT INITIAL.
      op-{k}-iv_{f} = iv_{f}.
    ELSEIF io_{f} IS SUPPLIED AND iv_{f} IS NOT SUPPLIED AND io_{f} IS BOUND.
      LOOP AT handles INTO previous.
        IF previous-r_{f} = io_{f}.
          op-{k}-io_{f} = sy-tabix.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF op-{k}-io_{f} = 0.
        invalid = 'Reference {f} is outside this transaction'.
      ENDIF.
    ELSE.
      invalid = 'Supply exactly one valid value or reference for {f}'.
    ENDIF.""")
            else:
                code.append(f'    op-{k}-iv_{f} = iv_{f}.')
                if p.optional:
                    code.append(f'    IF iv_{f} IS SUPPLIED.\n      op-{k}-has_{f} = abap_true.\n    ENDIF.')
        code.append('    enqueue( operation = op handle = handle ).\n  ENDMETHOD.\n')
    emit('business', 'zapi_cl_session', template('session', INTERFACES=join(interfaces),
         METHODS=join(code), FINISH=join(finish) or '          WHEN OTHERS.\n            CLEAR idx.', HANDLES=join(handles)))
