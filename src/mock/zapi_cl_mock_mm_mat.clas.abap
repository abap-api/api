CLASS zapi_cl_mock_mm_mat DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS begin.
    METHODS finish IMPORTING publish TYPE abap_bool.
    METHODS read CHANGING op TYPE zapi_if_batch=>ty_mm_mat_read error TYPE string.
ENDCLASS.

CLASS zapi_cl_mock_mm_mat IMPLEMENTATION.
  METHOD begin.
  ENDMETHOD.

  METHOD read.
    DATA row TYPE zapi_if_types=>ty_stock.
    CASE op-iv_matnr.
      WHEN '4711'.
        op-out_description = 'Hex bolt M8'.
      WHEN '4712'.
        op-out_description = 'Washer M8'.
      WHEN OTHERS.
        error = 'Material not found'.
        RETURN.
    ENDCASE.
    op-out_matnr = op-iv_matnr.
    IF op-has_werks = abap_false OR op-iv_werks = '1000'.
      row-werks = '1000'.
      row-quantity = 120.
      APPEND row TO op-out_stocks.
    ENDIF.
    IF op-has_werks = abap_false OR op-iv_werks = '2000'.
      row-werks = '2000'.
      row-quantity = 48.
      APPEND row TO op-out_stocks.
    ENDIF.
  ENDMETHOD.

  METHOD finish.
  ENDMETHOD.
ENDCLASS.
