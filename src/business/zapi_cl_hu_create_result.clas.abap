CLASS zapi_cl_hu_create_result DEFINITION PUBLIC INHERITING FROM zapi_cl_result
  FINAL CREATE PRIVATE GLOBAL FRIENDS zapi_cl_session.
  PUBLIC SECTION.
    INTERFACES zapi_if_ref_exidv.
    DATA exidv TYPE zapi_if_types=>ty_exidv READ-ONLY.
    METHODS ref_exidv RETURNING VALUE(result) TYPE REF TO zapi_if_ref_exidv.
ENDCLASS.

CLASS zapi_cl_hu_create_result IMPLEMENTATION.
  METHOD ref_exidv.
    result = me.
  ENDMETHOD.
ENDCLASS.
