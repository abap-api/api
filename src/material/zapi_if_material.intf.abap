"! Materials: the description and the unrestricted-use stock per plant.
INTERFACE zapi_if_material PUBLIC.
  TYPES ty_description TYPE c LENGTH 40.
  TYPES:
    "! Unrestricted-use stock of one plant in the base unit of the material
    BEGIN OF ty_stock,
      werks    TYPE zapi_if_types=>ty_werks,
      quantity TYPE zapi_if_types=>ty_quantity,
    END OF ty_stock.
  TYPES ty_stocks TYPE STANDARD TABLE OF ty_stock WITH DEFAULT KEY.
  TYPES:
    "! The material is required. With a plant only the stock of that plant is returned.
    BEGIN OF ty_read_request,
      matnr TYPE zapi_if_types=>ty_matnr,
      werks TYPE zapi_if_types=>ty_werks,
    END OF ty_read_request.
  TYPES:
    BEGIN OF ty_read_response,
      matnr       TYPE zapi_if_types=>ty_matnr,
      description TYPE ty_description,
      unit        TYPE zapi_if_types=>ty_unit,
      stocks      TYPE ty_stocks,
    END OF ty_read_response.

  "! Reads a material with its stock per plant.
  "! @raising zapi_cx_error | The material does not exist or may not be read
  "! @raising zapi_cx_unknown | Remote only: no answer; a read can simply be repeated
  METHODS read
    IMPORTING is_request         TYPE ty_read_request
    RETURNING VALUE(rs_response) TYPE ty_read_response
    RAISING   zapi_cx_error
              zapi_cx_unknown.
ENDINTERFACE.
