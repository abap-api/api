"! The client side of the protocol: one operation as one JSON POST.
"! Request  {"version":1,"operation":"hu.create","request_id":"...","data":{...}}
"! Answer   {"status":"ok","data":{...}} or {"status":"error","messages":[...]}
CLASS zapi_cl_remote DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING io_transport TYPE REF TO zapi_if_transport.
    "! Sends one operation and reads its answer into cs_response.
    "! @parameter iv_write | The operation changes data: it is sent with a request id
    "! @parameter iv_request_id | The id of an earlier attempt to repeat; a new one if empty
    "! @raising zapi_cx_error | The server answered with an error; nothing was changed
    "! @raising zapi_cx_unknown | No valid answer; repeat with the request id it carries
    METHODS call
      IMPORTING iv_operation  TYPE string
                iv_write      TYPE abap_bool DEFAULT abap_false
                iv_request_id TYPE zapi_if_types=>ty_request_id OPTIONAL
                is_request    TYPE any
      CHANGING  cs_response   TYPE any
      RAISING   zapi_cx_error
                zapi_cx_unknown.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_answer,
        status   TYPE string,
        messages TYPE zapi_if_types=>ty_messages,
      END OF ty_answer.
    DATA transport TYPE REF TO zapi_if_transport.
    METHODS new_id
      RETURNING VALUE(result) TYPE zapi_if_types=>ty_request_id
      RAISING   zapi_cx_error.
ENDCLASS.

CLASS zapi_cl_remote IMPLEMENTATION.
  METHOD constructor.
    transport = io_transport.
  ENDMETHOD.

  METHOD new_id.
    TRY.
        result = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_root.
        CLEAR result.
    ENDTRY.
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'No request id could be created'.
    ENDIF.
  ENDMETHOD.

  METHOD call.
    DATA lv_id TYPE zapi_if_types=>ty_request_id.
    DATA lv_body TYPE string.
    DATA lv_reply TYPE string.
    DATA lv_error TYPE string.
    DATA lv_data TYPE string.
    DATA ls_answer TYPE ty_answer.
    DATA lx_error TYPE REF TO zapi_cx_error.
    IF transport IS NOT BOUND.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'No transport configured'.
    ENDIF.
    lv_id = iv_request_id.
    IF iv_write = abap_true AND lv_id IS INITIAL.
      lv_id = new_id( ).
    ENDIF.
    lv_data = zapi_cl_json=>stringify( is_request ).
    lv_body = |\{"version":1,"operation":{ zapi_cl_json=>quote( iv_operation ) }|.
    IF lv_id IS NOT INITIAL.
      lv_body = |{ lv_body },"request_id":{ zapi_cl_json=>quote( lv_id ) }|.
    ENDIF.
    CONCATENATE lv_body `,"data":` lv_data `}` INTO lv_body.
    transport->post( EXPORTING iv_body  = lv_body
                     IMPORTING ev_body  = lv_reply
                               ev_error = lv_error ).
    IF lv_error IS NOT INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_unknown
        EXPORTING
          iv_text       = lv_error
          iv_request_id = lv_id.
    ENDIF.
    TRY.
        zapi_cl_json=>parse( EXPORTING iv_json = lv_reply
                             CHANGING  cs_data = ls_answer ).
        IF ls_answer-status = `ok`.
          lv_data = zapi_cl_json=>member( iv_json = lv_reply
                                          iv_name = `data` ).
          zapi_cl_json=>parse( EXPORTING iv_json = lv_data
                               CHANGING  cs_data = cs_response ).
        ENDIF.
      CATCH zapi_cx_error INTO lx_error.
        RAISE EXCEPTION TYPE zapi_cx_unknown
          EXPORTING
            iv_text       = 'The answer could not be read'
            iv_request_id = lv_id
            previous      = lx_error.
    ENDTRY.
    CASE ls_answer-status.
      WHEN `ok`.
        RETURN.
      WHEN `error`.
        IF ls_answer-messages IS INITIAL.
          RAISE EXCEPTION TYPE zapi_cx_error
            EXPORTING
              iv_text = 'Request failed'.
        ENDIF.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            it_messages = ls_answer-messages.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zapi_cx_unknown
          EXPORTING
            iv_text       = 'The server could not say whether the request was executed'
            iv_request_id = lv_id.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
