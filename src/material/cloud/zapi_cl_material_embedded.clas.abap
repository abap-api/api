"! ABAP Cloud has no released API for material stock that this class could call on
"! every system. Use a remote destination, or pass your own implementation of
"! zapi_if_material to the handler and to your callers.
CLASS zapi_cl_material_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_material.
ENDCLASS.

CLASS zapi_cl_material_embedded IMPLEMENTATION.
  METHOD zapi_if_material~read.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        iv_text = 'No local material API in ABAP Cloud. Use a remote destination'.
  ENDMETHOD.
ENDCLASS.
