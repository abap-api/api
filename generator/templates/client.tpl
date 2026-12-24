CLASS zapi_cl_remote DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_batch.
    METHODS constructor IMPORTING io_transport TYPE REF TO zapi_if_transport.
  PRIVATE SECTION.
    DATA transport TYPE REF TO zapi_if_transport.
ENDCLASS.

CLASS zapi_cl_remote IMPLEMENTATION.
  METHOD constructor.
    transport = io_transport.
  ENDMETHOD.

  METHOD zapi_if_batch~execute.
    DATA op TYPE zapi_if_batch=>ty_operation.
    DATA body TYPE string.
    DATA reply TYPE string.
    DATA wire TYPE REF TO zapi_cl_wire.
    DATA slots TYPE zapi_if_batch=>ty_operations.
    DATA message TYPE string.
    DATA family TYPE string.
    DATA obj TYPE string.
    DATA method_name TYPE string.
    CLEAR et_replies.
    ev_error = 'Invalid batch request'.
    IF transport IS NOT BOUND OR it_operations IS INITIAL OR lines( it_operations ) > 1000.
      RETURN.
    ENDIF.
    LOOP AT it_operations INTO op.
      SPLIT op-kind AT '.' INTO obj method_name.
      IF family IS INITIAL.
        family = obj.
      ELSEIF family <> obj.
        family = 'business'.
        EXIT.
      ENDIF.
    ENDLOOP.
    body = '{"api":"' && family && '/1","operations":['.
    LOOP AT it_operations INTO op.
      IF sy-tabix > 1.
        body = body && ','.
      ENDIF.
      SPLIT op-kind AT '.' INTO obj method_name.
      body = body && '{'.
      IF family = 'business'.
        body = body && '"object":"' && obj && '",'.
      ENDIF.
      body = body && '"method":"' && method_name && '"'.
      CASE op-kind.
@ENCODE@
        WHEN OTHERS.
          RETURN.
      ENDCASE.
      body = body && '}'.
    ENDLOOP.
    body = body && ']}'.
    IF strlen( body ) > 1048576.
      RETURN.
    ENDIF.
    CLEAR ev_error.
    transport->post( EXPORTING iv_body = body IMPORTING ev_body = reply ev_error = ev_error ).
    IF ev_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    ev_error = 'Invalid response. Commit status unknown'.
    CREATE OBJECT wire EXPORTING body = reply.
    IF wire->take( '{"error":' ) = abap_true.
      message = wire->text( 1024 ).
      IF wire->take( '}' ) = abap_true AND wire->done( ) = abap_true AND message IS NOT INITIAL.
        ev_error = message.
      ENDIF.
      RETURN.
    ENDIF.
    wire->expect( '{"results":[' ).
    LOOP AT it_operations INTO op.
      IF sy-tabix > 1.
        wire->expect( ',' ).
      ENDIF.
      CASE op-kind.
@READ@
      ENDCASE.
      APPEND op TO slots.
    ENDLOOP.
    wire->expect( ']}' ).
    IF wire->done( ) = abap_true.
      et_replies = slots.
      CLEAR ev_error.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
