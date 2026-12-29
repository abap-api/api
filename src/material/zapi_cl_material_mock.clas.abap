"! Two fixed materials for tests and demos: 4711 and 4712, each with stock in
"! plants 1000 and 2000.
CLASS zapi_cl_material_mock DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_material.
ENDCLASS.

CLASS zapi_cl_material_mock IMPLEMENTATION.
  METHOD zapi_if_material~read.
    DATA ls_stock TYPE zapi_if_material=>ty_stock.
    CASE is_request-matnr.
      WHEN '4711'.
        rs_response-description = 'Hex bolt M8'.
      WHEN '4712'.
        rs_response-description = 'Washer M8'.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = 'Material not found'.
    ENDCASE.
    rs_response-matnr = is_request-matnr.
    rs_response-unit = 'ST'.
    IF is_request-werks IS INITIAL OR is_request-werks = '1000'.
      ls_stock-werks = '1000'.
      ls_stock-quantity = 120.
      APPEND ls_stock TO rs_response-stocks.
    ENDIF.
    IF is_request-werks IS INITIAL OR is_request-werks = '2000'.
      ls_stock-werks = '2000'.
      ls_stock-quantity = 48.
      APPEND ls_stock TO rs_response-stocks.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
