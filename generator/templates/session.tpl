CLASS zapi_cl_session DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_business.
@INTERFACES@
    METHODS constructor IMPORTING io_executor TYPE REF TO zapi_if_batch.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_handle,
        outcome TYPE REF TO zapi_cl_result,
@HANDLES@
      END OF ty_handle.
    DATA executor TYPE REF TO zapi_if_batch.
    DATA active TYPE abap_bool.
    DATA invalid TYPE string.
    DATA operations TYPE zapi_if_batch=>ty_operations.
    DATA handles TYPE STANDARD TABLE OF ty_handle WITH DEFAULT KEY.
    METHODS enqueue IMPORTING operation TYPE zapi_if_batch=>ty_operation
                              handle TYPE ty_handle.
    METHODS finish IMPORTING reason TYPE string
                             replies TYPE zapi_if_batch=>ty_operations OPTIONAL.
    METHODS flush RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
ENDCLASS.

CLASS zapi_cl_session IMPLEMENTATION.
  METHOD constructor.
    executor = io_executor.
  ENDMETHOD.

@METHODS@
  METHOD zapi_if_business~begin.
    CREATE OBJECT result.
    IF active = abap_true.
      invalid = 'Nested transactions are not supported'.
      result->message = invalid.
      result->is_error = abap_true.
    ELSE.
      active = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD enqueue.
    APPEND operation TO operations.
    APPEND handle TO handles.
    handle-outcome->pending = abap_true.
    IF invalid IS NOT INITIAL.
      handle-outcome->is_error = abap_true.
      handle-outcome->message = invalid.
    ENDIF.
    IF active = abap_false.
      flush( ).
    ENDIF.
  ENDMETHOD.

  METHOD zapi_if_business~commit.
    IF active = abap_false.
      CREATE OBJECT result.
      result->is_error = abap_true.
      result->message = 'No active transaction'.
      RETURN.
    ENDIF.
    result = flush( ).
  ENDMETHOD.

  METHOD flush.
    DATA replies TYPE zapi_if_batch=>ty_operations.
    DATA error TYPE string.
    CREATE OBJECT result.
    error = invalid.
    IF executor IS NOT BOUND.
      error = 'No business backend configured'.
    ENDIF.
    IF error IS INITIAL AND operations IS NOT INITIAL.
      executor->execute( EXPORTING it_operations = operations
                         IMPORTING et_replies = replies ev_error = error ).
    ENDIF.
    IF error IS NOT INITIAL.
      result->is_error = abap_true.
      result->message = error.
    ENDIF.
    finish( reason = error replies = replies ).
  ENDMETHOD.

  METHOD zapi_if_business~rollback.
    finish( reason = 'Transaction cancelled' ).
  ENDMETHOD.

  METHOD finish.
    DATA handle TYPE ty_handle.
    DATA idx TYPE i.
    DATA reply TYPE zapi_if_batch=>ty_operation.
    LOOP AT handles INTO handle.
      idx = sy-tabix.
      handle-outcome->pending = abap_false.
      IF reason IS NOT INITIAL.
        handle-outcome->is_error = abap_true.
        handle-outcome->message = reason.
      ELSE.
        READ TABLE replies INDEX idx INTO reply.
        CASE reply-kind.
@FINISH@
        ENDCASE.
      ENDIF.
    ENDLOOP.
    CLEAR: active, invalid, operations, handles.
  ENDMETHOD.
ENDCLASS.
