"! ABAP Cloud has no released API for handling units that this class could call on
"! every system. Use a remote destination, or pass your own implementation of
"! zapi_if_hu to the handler and to your callers.
CLASS zapi_cl_hu_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu.
ENDCLASS.

CLASS zapi_cl_hu_embedded IMPLEMENTATION.
  METHOD zapi_if_hu~create.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        iv_text = 'No local handling unit API in ABAP Cloud. Use a remote destination'.
  ENDMETHOD.

  METHOD zapi_if_hu~pack.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        iv_text = 'No local handling unit API in ABAP Cloud. Use a remote destination'.
  ENDMETHOD.
ENDCLASS.
