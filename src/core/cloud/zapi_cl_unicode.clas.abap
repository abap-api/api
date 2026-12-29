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
    DATA lv_bytes TYPE xstring.
    DATA lo_in TYPE REF TO if_abap_conv_in.
    TRY.
        lv_bytes = iv_hex.
        lo_in = cl_abap_conv_codepage=>create_in( codepage = `UTF-16BE` ).
        result = lo_in->convert( lv_bytes ).
      CATCH cx_root.
        result = `?`.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
