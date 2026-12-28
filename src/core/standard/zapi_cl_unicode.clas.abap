"! UTF-16 code units to text, for the \uXXXX escapes of JSON.
CLASS zapi_cl_unicode DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! @parameter iv_hex | Four hex digits per code unit, surrogate pairs in order
    CLASS-METHODS from_utf16
      IMPORTING iv_hex        TYPE string
      RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zapi_cl_unicode IMPLEMENTATION.
  METHOD from_utf16.
    DATA lv_off TYPE i.
    DATA lv_unit TYPE c LENGTH 4.
    DATA lv_char TYPE c LENGTH 1.
    WHILE lv_off < strlen( iv_hex ).
      lv_unit = iv_hex+lv_off(4).
      lv_char = cl_abap_conv_in_ce=>uccp( lv_unit ).
      CONCATENATE result lv_char INTO result RESPECTING BLANKS.
      lv_off = lv_off + 4.
    ENDWHILE.
  ENDMETHOD.
ENDCLASS.
