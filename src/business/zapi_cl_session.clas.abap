CLASS zapi_cl_session DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_business.
    INTERFACES zapi_if_sd_hu.
    METHODS constructor IMPORTING io_executor TYPE REF TO zapi_if_hu_executor.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_handle,
        outcome TYPE REF TO zapi_cl_result,
        created TYPE REF TO zapi_cl_hu_create_result,
      END OF ty_handle.
    DATA executor TYPE REF TO zapi_if_hu_executor.
    DATA active TYPE abap_bool.
    DATA invalid TYPE string.
    DATA operations TYPE zapi_if_hu_executor=>ty_operations.
    DATA handles TYPE STANDARD TABLE OF ty_handle WITH DEFAULT KEY.
    METHODS enqueue IMPORTING operation TYPE zapi_if_hu_executor=>ty_operation
                              handle TYPE ty_handle.
    METHODS finish IMPORTING reason TYPE string
                             numbers TYPE zapi_if_hu_executor=>ty_numbers OPTIONAL.
    METHODS flush RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
ENDCLASS.

CLASS zapi_cl_session IMPLEMENTATION.
  METHOD constructor.
    executor = io_executor.
  ENDMETHOD.

  METHOD zapi_if_business~sd_hu.
    result = me.
  ENDMETHOD.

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

  METHOD zapi_if_sd_hu~create.
    DATA op TYPE zapi_if_hu_executor=>ty_operation.
    DATA handle TYPE ty_handle.
    CREATE OBJECT result.
    handle-outcome = result.
    handle-created = result.
    op-kind = zapi_if_hu_executor=>create_hu.
    op-vhilm = iv_vhilm.
    op-werks = iv_werks.
    enqueue( operation = op handle = handle ).
  ENDMETHOD.

  METHOD zapi_if_sd_hu~pack_material.
    DATA op TYPE zapi_if_hu_executor=>ty_operation.
    DATA handle TYPE ty_handle.
    DATA previous TYPE ty_handle.
    DATA token TYPE REF TO zapi_if_ref_exidv.
    CREATE OBJECT result.
    handle-outcome = result.
    op-kind = zapi_if_hu_executor=>pack.
    op-matnr = iv_matnr.
    op-quantity = iv_quantity.
    op-unit = iv_unit.

    IF iv_exidv IS SUPPLIED AND io_exidv IS NOT SUPPLIED AND iv_exidv IS NOT INITIAL.
      op-exidv = iv_exidv.
    ELSEIF io_exidv IS SUPPLIED AND iv_exidv IS NOT SUPPLIED AND io_exidv IS BOUND.
      LOOP AT handles INTO previous.
        IF previous-created IS BOUND.
          token = previous-created.
          IF token = io_exidv.
            op-source_index = sy-tabix.
            EXIT.
          ENDIF.
        ENDIF.
      ENDLOOP.
      IF op-source_index = 0.
        invalid = 'HU reference must belong to an earlier create in this transaction'.
      ENDIF.
    ELSE.
      invalid = 'Supply exactly one valid HU number or HU reference'.
    ENDIF.
    enqueue( operation = op handle = handle ).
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
    DATA numbers TYPE zapi_if_hu_executor=>ty_numbers.
    DATA error TYPE string.
    CREATE OBJECT result.
    error = invalid.
    IF error IS INITIAL AND operations IS NOT INITIAL.
      executor->execute( EXPORTING it_operations = operations
                         IMPORTING et_numbers = numbers ev_error = error ).
    ENDIF.
    IF error IS NOT INITIAL.
      result->is_error = abap_true.
      result->message = error.
    ENDIF.
    finish( reason = error numbers = numbers ).
  ENDMETHOD.

  METHOD zapi_if_business~rollback.
    finish( reason = 'Transaction cancelled' ).
  ENDMETHOD.

  METHOD finish.
    DATA handle TYPE ty_handle.
    DATA idx TYPE i.
    LOOP AT handles INTO handle.
      idx = sy-tabix.
      handle-outcome->pending = abap_false.
      IF reason IS NOT INITIAL.
        handle-outcome->is_error = abap_true.
        handle-outcome->message = reason.
      ELSEIF handle-created IS BOUND.
        READ TABLE numbers INDEX idx INTO handle-created->exidv.
      ENDIF.
    ENDLOOP.
    CLEAR: active, invalid, operations, handles.
  ENDMETHOD.
ENDCLASS.
