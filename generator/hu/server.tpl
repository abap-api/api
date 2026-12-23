CLASS zapi_cl_dispatch_hu DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS dispatch
      IMPORTING iv_body TYPE string
                io_executor TYPE REF TO zapi_if_hu_executor
      RETURNING VALUE(response) TYPE string.
ENDCLASS.

CLASS zapi_cl_dispatch_hu IMPLEMENTATION.
  METHOD dispatch.
    DATA api TYPE REF TO zapi_if_business.
    DATA hu TYPE REF TO zapi_if_sd_hu.
    DATA wire TYPE REF TO zapi_cl_wire.
    DATA op TYPE zapi_if_hu_executor=>ty_operation.
    DATA name TYPE string.
    DATA raw TYPE string.
    DATA outcome TYPE REF TO zapi_cl_result.
    DATA created TYPE REF TO @CLASS@.
    DATA slots TYPE STANDARD TABLE OF REF TO @CLASS@ WITH DEFAULT KEY.
    DATA ref TYPE REF TO zapi_if_ref_@FIELD@.
    response = '{"error":"Invalid HU request"}'.
    IF io_executor IS NOT BOUND.
      RETURN.
    ENDIF.
    CREATE OBJECT wire EXPORTING body = iv_body.
    IF wire->take( '{"api":"sd_hu/1","operations":[' ) = abap_false.
      RETURN.
    ENDIF.
    " Each request owns an isolated queue. No backend call until fully parsed.
    CREATE OBJECT api TYPE zapi_cl_session EXPORTING io_executor = io_executor.
    hu = api->sd_hu( ).
    api->begin( ).
    DO.
      IF lines( slots ) >= 1000 OR wire->take( '{"method":' ) = abap_false.
        RETURN.
      ENDIF.
      name = wire->text( 30 ).
      CLEAR: op, created, ref.
      CASE name.
@DECODE@
        WHEN OTHERS.
          RETURN.
      ENDCASE.
      APPEND created TO slots.
      IF wire->take( '}' ) = abap_false.
        RETURN.
      ENDIF.
      IF wire->take( ',' ) = abap_false.
        EXIT.
      ENDIF.
    ENDDO.
    IF wire->take( ']}' ) = abap_false OR wire->done( ) = abap_false.
      RETURN.
    ENDIF.
    outcome = api->commit( ).
    IF outcome->is_error = abap_true.
      response = '{"error":' && zapi_cl_wire=>quote( outcome->message ) && '}'.
      RETURN.
    ENDIF.
    response = '{"results":['.
    LOOP AT slots INTO created.
      IF sy-tabix > 1.
        response = response && ','.
      ENDIF.
      IF created IS BOUND.
        response = response && '{"@FIELD@":' && zapi_cl_wire=>quote( |{ created->@FIELD@ }| ) && '}'.
      ELSE.
        response = response && '{}'.
      ENDIF.
    ENDLOOP.
    response = response && ']}'.
  ENDMETHOD.
ENDCLASS.
