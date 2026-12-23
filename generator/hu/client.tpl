CLASS zapi_cl_remote_hu DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu_executor.
    METHODS constructor IMPORTING io_transport TYPE REF TO zapi_if_transport.
  PRIVATE SECTION.
    DATA transport TYPE REF TO zapi_if_transport.
ENDCLASS.

CLASS zapi_cl_remote_hu IMPLEMENTATION.
  METHOD constructor.
    transport = io_transport.
  ENDMETHOD.

  METHOD zapi_if_hu_executor~execute.
    DATA op TYPE zapi_if_hu_executor=>ty_operation.
    DATA body TYPE string.
    DATA reply TYPE string.
    DATA wire TYPE REF TO zapi_cl_wire.
    DATA slots TYPE zapi_if_hu_executor=>ty_numbers.
    DATA number TYPE zapi_if_types=>ty_@FIELD@.
    DATA message TYPE string.
    CLEAR et_numbers.
    ev_error = 'Invalid HU request'.
    IF transport IS NOT BOUND OR it_operations IS INITIAL OR lines( it_operations ) > 1000.
      RETURN.
    ENDIF.
    body = '{"api":"sd_hu/1","operations":['.
    LOOP AT it_operations INTO op.
      IF sy-tabix > 1.
        body = body && ','.
      ENDIF.
      CASE op-kind.
@ENCODE@
        WHEN OTHERS.
          RETURN.
      ENDCASE.
      body = body && '}'.
    ENDLOOP.
    body = body && ']}'.
    CLEAR ev_error.
    transport->post( EXPORTING iv_body = body IMPORTING ev_body = reply ev_error = ev_error ).
    IF ev_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    ev_error = 'Invalid HU response. Commit status unknown'.
    CREATE OBJECT wire EXPORTING body = reply.
    IF wire->take( '{"error":' ) = abap_true.
      message = wire->text( 1024 ).
      IF wire->take( '}' ) = abap_true AND wire->done( ) = abap_true AND message IS NOT INITIAL.
        ev_error = message.
      ENDIF.
      RETURN.
    ENDIF.
    IF wire->take( '{"results":[' ) = abap_false.
      RETURN.
    ENDIF.
    LOOP AT it_operations INTO op.
      IF sy-tabix > 1 AND wire->take( ',' ) = abap_false.
        RETURN.
      ENDIF.
      CLEAR number.
      CASE op-kind.
@RESULTS@
      ENDCASE.
      APPEND number TO slots.
    ENDLOOP.
    IF wire->take( ']}' ) = abap_true AND wire->done( ) = abap_true.
      et_numbers = slots.
      CLEAR ev_error.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
