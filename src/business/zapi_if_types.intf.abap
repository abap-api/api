INTERFACE zapi_if_types PUBLIC.
  TYPES ty_exidv TYPE c LENGTH 20.
  TYPES ty_matnr TYPE c LENGTH 40.
  TYPES ty_werks TYPE c LENGTH 4.
  TYPES ty_unit TYPE c LENGTH 3.
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_text TYPE c LENGTH 60.
  TYPES: BEGIN OF ty_stock,
           werks TYPE ty_werks,
           quantity TYPE ty_quantity,
         END OF ty_stock.
  TYPES ty_stocks TYPE STANDARD TABLE OF ty_stock WITH DEFAULT KEY.
ENDINTERFACE.
