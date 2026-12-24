CLASS zapi_cl_dispatch DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS dispatch
      IMPORTING iv_body TYPE string io_executor TYPE REF TO zapi_if_batch
      RETURNING VALUE(response) TYPE string.
ENDCLASS.

CLASS zapi_cl_dispatch IMPLEMENTATION.
  METHOD dispatch.
    DATA wire TYPE REF TO zapi_cl_wire.
    DATA op TYPE zapi_if_batch=>ty_operation.
    DATA ops TYPE zapi_if_batch=>ty_operations.
    DATA replies TYPE zapi_if_batch=>ty_operations.
    DATA raw TYPE string.
    DATA error TYPE string.
    DATA family TYPE string.
    DATA obj TYPE string.
    DATA method_name TYPE string.
    response = '{"error":"Invalid batch request"}'.
    IF io_executor IS NOT BOUND.
      RETURN.
    ENDIF.
    CREATE OBJECT wire EXPORTING body = iv_body.
    wire->expect( '{"api":' ).
    raw = wire->text( 32 ).
    SPLIT raw AT '/' INTO family method_name.
    IF raw <> family && '/1'.
      RETURN.
    ENDIF.
    wire->expect( ',"operations":[' ).
    DO.
      IF lines( ops ) >= 1000 OR wire->failed = abap_true.
        RETURN.
      ENDIF.
      CLEAR op.
      wire->expect( '{' ).
      obj = family.
      IF family = 'business'.
        wire->expect( '"object":' ).
        obj = wire->text( 30 ).
        wire->expect( ',' ).
      ENDIF.
      wire->expect( '"method":' ).
      method_name = wire->text( 30 ).
      op-kind = obj && '.' && method_name.
      CASE op-kind.
@DECODE@
        WHEN OTHERS.
          RETURN.
      ENDCASE.
      wire->expect( '}' ).
      zapi_cl_links=>validate( EXPORTING previous = ops resolve = abap_false
                               IMPORTING error = error CHANGING op = op ).
      IF error IS NOT INITIAL OR wire->failed = abap_true.
        RETURN.
      ENDIF.
      APPEND op TO ops.
      IF wire->take( ',' ) = abap_false.
        EXIT.
      ENDIF.
    ENDDO.
    wire->expect( ']}' ).
    IF wire->done( ) = abap_false.
      RETURN.
    ENDIF.
    io_executor->execute( EXPORTING it_operations = ops IMPORTING et_replies = replies ev_error = error ).
    IF error IS NOT INITIAL.
      response = '{"error":' && zapi_cl_wire=>quote( error ) && '}'.
      RETURN.
    ENDIF.
    response = '{"results":['.
    LOOP AT replies INTO op.
      IF sy-tabix > 1.
        response = response && ','.
      ENDIF.
      CASE op-kind.
@WRITE@
      ENDCASE.
    ENDLOOP.
    response = response && ']}'.
  ENDMETHOD.
ENDCLASS.
