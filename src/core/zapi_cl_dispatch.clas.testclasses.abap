CLASS ltcl_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zapi_if_handler.
    DATA runs TYPE i READ-ONLY.
ENDCLASS.

CLASS ltcl_handler IMPLEMENTATION.
  METHOD zapi_if_handler~is_write.
    CASE iv_action.
      WHEN `post` OR `break`.
        result = abap_true.
      WHEN `read`.
        result = abap_false.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = 'Operation not available'.
    ENDCASE.
  ENDMETHOD.

  METHOD zapi_if_handler~run.
    IF iv_action = `break`.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Posting failed'.
    ENDIF.
    runs = runs + 1.
    result = |\{"run":{ runs },"echo":{ iv_data }\}|.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_dispatch DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA luw TYPE REF TO zapi_cl_luw_memory.
    DATA handler TYPE REF TO ltcl_handler.
    DATA dispatch TYPE REF TO zapi_cl_dispatch.
    METHODS setup.
    METHODS run
      IMPORTING iv_operation  TYPE string
                iv_id         TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE string.
    METHODS assert_error
      IMPORTING iv_answer TYPE string
                iv_text   TYPE string.
    METHODS write_once FOR TESTING.
    METHODS id_required FOR TESTING.
    METHODS id_of_another_request FOR TESTING.
    METHODS failed_write_frees_id FOR TESTING.
    METHODS read_without_commit FOR TESTING.
    METHODS not_registered FOR TESTING.
    METHODS malformed FOR TESTING.
ENDCLASS.

CLASS ltcl_dispatch IMPLEMENTATION.
  METHOD setup.
    CREATE OBJECT luw.
    CREATE OBJECT handler.
    CREATE OBJECT dispatch
      EXPORTING
        io_luw = luw.
    dispatch->register( iv_object  = `demo`
                        io_handler = handler ).
  ENDMETHOD.

  METHOD run.
    DATA lv_body TYPE string.
    lv_body = |\{"data":\{"a":1\},"operation":"{ iv_operation }","version":1|.
    IF iv_id IS NOT INITIAL.
      lv_body = |{ lv_body },"request_id":"{ iv_id }"|.
    ENDIF.
    result = dispatch->run( |{ lv_body }\}| ).
  ENDMETHOD.

  METHOD assert_error.
    cl_abap_unit_assert=>assert_char_cp( act = iv_answer
                                         exp = |\{"status":"error",*{ iv_text }*| ).
  ENDMETHOD.

  METHOD write_once.
    DATA lv_first TYPE string.
    lv_first = run( iv_operation = `demo.post`
                    iv_id        = `A1` ).
    cl_abap_unit_assert=>assert_equals( act = lv_first
                                        exp = `{"status":"ok","data":{"run":1,"echo":{"a":1}}}` ).
    cl_abap_unit_assert=>assert_equals( act = run( iv_operation = `demo.post`
                                                   iv_id        = `A1` )
                                        exp = lv_first ).
    cl_abap_unit_assert=>assert_equals( act = handler->runs
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = luw->commits
                                        exp = 1 ).
    run( iv_operation = `demo.post`
         iv_id        = `A2` ).
    cl_abap_unit_assert=>assert_equals( act = handler->runs
                                        exp = 2 ).
  ENDMETHOD.

  METHOD id_required.
    assert_error( iv_answer = run( `demo.post` )
                  iv_text   = `request id` ).
    cl_abap_unit_assert=>assert_equals( act = handler->runs
                                        exp = 0 ).
  ENDMETHOD.

  METHOD id_of_another_request.
    run( iv_operation = `demo.post`
         iv_id        = `A1` ).
    assert_error( iv_answer = run( iv_operation = `demo.break`
                                   iv_id        = `A1` )
                  iv_text   = `in use` ).
  ENDMETHOD.

  METHOD failed_write_frees_id.
    assert_error( iv_answer = run( iv_operation = `demo.break`
                                   iv_id        = `A1` )
                  iv_text   = `Posting failed` ).
    cl_abap_unit_assert=>assert_equals( act = luw->rollbacks
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = luw->commits
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_char_cp( act = run( iv_operation = `demo.post`
                                                    iv_id        = `A1` )
                                         exp = `{"status":"ok"*` ).
  ENDMETHOD.

  METHOD read_without_commit.
    cl_abap_unit_assert=>assert_char_cp( act = run( `demo.read` )
                                         exp = `{"status":"ok"*` ).
    cl_abap_unit_assert=>assert_equals( act = luw->commits
                                        exp = 0 ).
  ENDMETHOD.

  METHOD not_registered.
    assert_error( iv_answer = run( `other.post` )
                  iv_text   = `not available` ).
    assert_error( iv_answer = run( `demo.delete` )
                  iv_text   = `not available` ).
    assert_error( iv_answer = run( `demo` )
                  iv_text   = `not available` ).
  ENDMETHOD.

  METHOD malformed.
    assert_error( iv_answer = dispatch->run( `{"version":1,` )
                  iv_text   = `Invalid JSON` ).
    assert_error( iv_answer = dispatch->run( `{"version":2,"operation":"demo.read"}` )
                  iv_text   = `version` ).
    cl_abap_unit_assert=>assert_equals( act = handler->runs
                                        exp = 0 ).
  ENDMETHOD.
ENDCLASS.
