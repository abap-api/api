"! Materials of this system: MARA, MAKT and the unrestricted-use stock of MARD.
"! A material the user may not read by its material group is reported like a missing
"! one; plants the user may not read are left out of the stock.
CLASS zapi_cl_material_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_material.
ENDCLASS.

CLASS zapi_cl_material_embedded IMPLEMENTATION.
  METHOD zapi_if_material~read.
    DATA lv_matnr TYPE matnr.
    DATA lv_matkl TYPE matkl.
    DATA ls_stock TYPE zapi_if_material=>ty_stock.
    DATA lt_stocks TYPE zapi_if_material=>ty_stocks.
    DATA lt_plants TYPE RANGE OF werks_d.
    DATA ls_plant LIKE LINE OF lt_plants.
    lv_matnr = zapi_cl_bapi=>matnr_in( is_request-matnr ).
    SELECT SINGLE matkl meins FROM mara INTO (lv_matkl, rs_response-unit) WHERE matnr = lv_matnr.
    IF sy-subrc = 0.
      AUTHORITY-CHECK OBJECT 'M_MATE_WGR' ID 'ACTVT' FIELD '03' ID 'MATKL' FIELD lv_matkl.
    ENDIF.
    IF sy-subrc <> 0.
      CLEAR rs_response.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Material not found'.
    ENDIF.
    rs_response-matnr = is_request-matnr.
    SELECT SINGLE maktx FROM makt INTO rs_response-description
      WHERE matnr = lv_matnr AND spras = sy-langu.
    IF is_request-werks IS NOT INITIAL.
      ls_plant-sign = 'I'.
      ls_plant-option = 'EQ'.
      ls_plant-low = is_request-werks.
      APPEND ls_plant TO lt_plants.
    ENDIF.
    SELECT werks SUM( labst ) FROM mard INTO TABLE lt_stocks
      WHERE matnr = lv_matnr AND werks IN lt_plants GROUP BY werks.
    LOOP AT lt_stocks INTO ls_stock.
      AUTHORITY-CHECK OBJECT 'M_MATE_WRK' ID 'ACTVT' FIELD '03' ID 'WERKS' FIELD ls_stock-werks.
      IF sy-subrc = 0.
        APPEND ls_stock TO rs_response-stocks.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
