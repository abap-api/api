"! @business
INTERFACE zapi_if_mm_mat PUBLIC.
  "! Read a material and available stock, optionally restricted to one plant.
  "! @result matnr TYPE zapi_if_types=>ty_matnr
  "! @result description TYPE zapi_if_types=>ty_text
  "! @result stocks TYPE zapi_if_types=>ty_stocks
  METHODS read
    IMPORTING VALUE(iv_matnr) TYPE zapi_if_types=>ty_matnr
              VALUE(iv_werks) TYPE zapi_if_types=>ty_werks OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zapi_cl_mm_mat_read_result.
ENDINTERFACE.
