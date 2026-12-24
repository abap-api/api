"! @business
INTERFACE zapi_if_sd_hu PUBLIC.
  "! @result exidv TYPE zapi_if_types=>ty_exidv
  METHODS create
    IMPORTING VALUE(iv_vhilm)    TYPE zapi_if_types=>ty_matnr
              VALUE(iv_werks)    TYPE zapi_if_types=>ty_werks
    RETURNING VALUE(result) TYPE REF TO zapi_cl_hu_create_result.

  "! Supply exactly one HU number or a handle to an earlier create in this LUW.
  METHODS pack_material
    IMPORTING VALUE(iv_exidv)    TYPE zapi_if_types=>ty_exidv OPTIONAL
              io_exidv           TYPE REF TO zapi_if_ref_exidv OPTIONAL
              VALUE(iv_matnr)    TYPE zapi_if_types=>ty_matnr OPTIONAL
              io_matnr           TYPE REF TO zapi_if_ref_matnr OPTIONAL
              VALUE(iv_quantity) TYPE zapi_if_types=>ty_quantity
              VALUE(iv_unit)     TYPE zapi_if_types=>ty_unit
              VALUE(iv_werks)    TYPE zapi_if_types=>ty_werks OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
ENDINTERFACE.
