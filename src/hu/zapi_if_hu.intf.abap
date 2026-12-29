"! Handling units. One call is one complete step: a handling unit is created with
"! its items, or items are packed into an existing one. Either all of it happens or
"! none of it.
INTERFACE zapi_if_hu PUBLIC.
  "! External handling unit number (EXIDV)
  TYPES ty_exidv TYPE c LENGTH 20.
  TYPES:
    "! A material to pack. Plant and storage location default to those of the request.
    BEGIN OF ty_item,
      matnr    TYPE zapi_if_types=>ty_matnr,
      quantity TYPE zapi_if_types=>ty_quantity,
      unit     TYPE zapi_if_types=>ty_unit,
      werks    TYPE zapi_if_types=>ty_werks,
      lgort    TYPE zapi_if_types=>ty_lgort,
      charg    TYPE zapi_if_types=>ty_charg,
    END OF ty_item.
  TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.
  TYPES:
    "! A new handling unit: packaging material and plant are required, items may be empty.
    BEGIN OF ty_create_request,
      vhilm TYPE zapi_if_types=>ty_matnr,
      werks TYPE zapi_if_types=>ty_werks,
      lgort TYPE zapi_if_types=>ty_lgort,
      exidv TYPE ty_exidv,
      items TYPE ty_items,
    END OF ty_create_request.
  TYPES:
    BEGIN OF ty_create_response,
      exidv TYPE ty_exidv,
    END OF ty_create_response.
  TYPES:
    "! Items for an existing handling unit: the number and at least one item are required.
    BEGIN OF ty_pack_request,
      exidv TYPE ty_exidv,
      werks TYPE zapi_if_types=>ty_werks,
      lgort TYPE zapi_if_types=>ty_lgort,
      items TYPE ty_items,
    END OF ty_pack_request.
  TYPES:
    BEGIN OF ty_pack_response,
      exidv TYPE ty_exidv,
    END OF ty_pack_response.

  "! Creates a handling unit with its items.
  "! @parameter iv_request_id | Remote only: the id of an earlier attempt to repeat
  "! @raising zapi_cx_error | Nothing was created
  "! @raising zapi_cx_unknown | Remote only: no answer; repeat with its request id
  METHODS create
    IMPORTING is_request         TYPE ty_create_request
              iv_request_id      TYPE zapi_if_types=>ty_request_id OPTIONAL
    RETURNING VALUE(rs_response) TYPE ty_create_response
    RAISING   zapi_cx_error
              zapi_cx_unknown.

  "! Packs items into an existing handling unit.
  "! @parameter iv_request_id | Remote only: the id of an earlier attempt to repeat
  "! @raising zapi_cx_error | Nothing was packed
  "! @raising zapi_cx_unknown | Remote only: no answer; repeat with its request id
  METHODS pack
    IMPORTING is_request         TYPE ty_pack_request
              iv_request_id      TYPE zapi_if_types=>ty_request_id OPTIONAL
    RETURNING VALUE(rs_response) TYPE ty_pack_response
    RAISING   zapi_cx_error
              zapi_cx_unknown.
ENDINTERFACE.
