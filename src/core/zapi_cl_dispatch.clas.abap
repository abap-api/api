"! The server side of the protocol: runs one request against the registered handlers.
"! A write is one unit of work: claimed by its request id, committed with its answer,
"! rolled back on any error. A repeated id returns the recorded answer and runs nothing.
CLASS zapi_cl_dispatch DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING io_luw TYPE REF TO zapi_if_luw.
    "! Makes the operations of one business object available, as "object.action".
    "! Register only what the authenticated caller may use: nothing else can be reached.
    METHODS register
      IMPORTING iv_object  TYPE string
                io_handler TYPE REF TO zapi_if_handler.
    "! Runs a request and returns the answer. Never raises.
    METHODS run
      IMPORTING iv_body       TYPE string
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_route,
        object  TYPE string,
        handler TYPE REF TO zapi_if_handler,
      END OF ty_route.
    TYPES:
      BEGIN OF ty_envelope,
        version    TYPE i,
        operation  TYPE string,
        request_id TYPE zapi_if_types=>ty_request_id,
      END OF ty_envelope.
    DATA luw TYPE REF TO zapi_if_luw.
    DATA routes TYPE STANDARD TABLE OF ty_route WITH DEFAULT KEY.
    METHODS execute
      IMPORTING iv_body       TYPE string
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error
                zapi_cx_unknown.
    METHODS failed
      IMPORTING iv_text       TYPE csequence
      RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zapi_cl_dispatch IMPLEMENTATION.
  METHOD constructor.
    luw = io_luw.
  ENDMETHOD.

  METHOD register.
    DATA ls_route TYPE ty_route.
    IF iv_object IS INITIAL OR io_handler IS NOT BOUND.
      RETURN.
    ENDIF.
    DELETE routes WHERE object = iv_object.
    ls_route-object = iv_object.
    ls_route-handler = io_handler.
    APPEND ls_route TO routes.
  ENDMETHOD.

  METHOD failed.
    result = |\{"status":"error","messages":[\{"type":"E","text":{ zapi_cl_json=>quote( iv_text ) }\}]\}|.
  ENDMETHOD.

  METHOD run.
    DATA lx_error TYPE REF TO zapi_cx_error.
    DATA lx_unknown TYPE REF TO zapi_cx_unknown.
    DATA lv_messages TYPE string.
    TRY.
        result = execute( iv_body ).
      CATCH zapi_cx_error INTO lx_error.
        luw->rollback( ).
        TRY.
            lv_messages = zapi_cl_json=>stringify( lx_error->messages ).
            CONCATENATE `{"status":"error","messages":` lv_messages `}` INTO result.
          CATCH zapi_cx_error.
            result = failed( 'Request failed' ).
        ENDTRY.
      CATCH zapi_cx_unknown INTO lx_unknown.
        result = |\{"status":"unknown","text":{ zapi_cl_json=>quote( lx_unknown->text ) }\}|.
      CATCH cx_root.
        luw->rollback( ).
        result = failed( 'Request failed' ).
    ENDTRY.
  ENDMETHOD.

  METHOD execute.
    DATA ls_envelope TYPE ty_envelope.
    DATA ls_route TYPE ty_route.
    DATA lv_object TYPE string.
    DATA lv_action TYPE string.
    DATA lv_data TYPE string.
    DATA lv_write TYPE abap_bool.
    zapi_cl_json=>parse( EXPORTING iv_json = iv_body
                         CHANGING  cs_data = ls_envelope ).
    IF ls_envelope-version <> 1.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Unsupported protocol version'.
    ENDIF.
    SPLIT ls_envelope-operation AT `.` INTO lv_object lv_action.
    READ TABLE routes INTO ls_route WITH KEY object = lv_object.
    IF sy-subrc <> 0 OR lv_action IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Operation not available'.
    ENDIF.
    lv_write = ls_route-handler->is_write( lv_action ).
    IF lv_write = abap_true.
      IF ls_envelope-request_id IS INITIAL.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = 'A write needs a request id'.
      ENDIF.
      result = luw->claim( iv_request_id = ls_envelope-request_id
                           iv_operation  = ls_envelope-operation ).
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDIF.
    lv_data = zapi_cl_json=>member( iv_json = iv_body
                                    iv_name = `data` ).
    IF lv_data IS INITIAL.
      lv_data = `{}`.
    ENDIF.
    lv_data = ls_route-handler->run( iv_action = lv_action
                                     iv_data   = lv_data ).
    CONCATENATE `{"status":"ok","data":` lv_data `}` INTO result.
    IF lv_write = abap_true.
      luw->commit( iv_request_id = ls_envelope-request_id
                   iv_answer     = result ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
