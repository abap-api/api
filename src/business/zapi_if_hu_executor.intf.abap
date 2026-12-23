"! Execute the entire batch atomically. References are one-based operation numbers.
INTERFACE zapi_if_hu_executor PUBLIC.
  CONSTANTS create_hu TYPE c VALUE 'C'.
  CONSTANTS pack TYPE c VALUE 'P'.
  TYPES:
    BEGIN OF ty_operation,
      kind TYPE c LENGTH 1,
      vhilm TYPE zapi_if_types=>ty_matnr,
      werks TYPE zapi_if_types=>ty_werks,
      exidv TYPE zapi_if_types=>ty_exidv,
      source_index TYPE i,
      matnr TYPE zapi_if_types=>ty_matnr,
      quantity TYPE zapi_if_types=>ty_quantity,
      unit TYPE zapi_if_types=>ty_unit,
    END OF ty_operation,
    ty_operations TYPE STANDARD TABLE OF ty_operation WITH DEFAULT KEY,
    ty_numbers TYPE STANDARD TABLE OF zapi_if_types=>ty_exidv WITH DEFAULT KEY.
  "! On success return one slot per operation. Only creates populate the slot.
  METHODS execute
    IMPORTING it_operations TYPE ty_operations
    EXPORTING et_numbers TYPE ty_numbers
              ev_error TYPE string.
ENDINTERFACE.
