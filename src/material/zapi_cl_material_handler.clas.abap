"! Serves the material API of a backend to remote callers.
CLASS zapi_cl_material_handler DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_handler.
    "! @parameter io_backend | Chosen by the server for the authenticated caller
    METHODS constructor
      IMPORTING io_backend TYPE REF TO zapi_if_material.
  PRIVATE SECTION.
    DATA backend TYPE REF TO zapi_if_material.
ENDCLASS.

CLASS zapi_cl_material_handler IMPLEMENTATION.
  METHOD constructor.
    backend = io_backend.
  ENDMETHOD.

  METHOD zapi_if_handler~is_write.
    IF iv_action <> `read`.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Operation not available'.
    ENDIF.
    result = abap_false.
  ENDMETHOD.

  METHOD zapi_if_handler~run.
    DATA ls_read TYPE zapi_if_material=>ty_read_request.
    DATA ls_material TYPE zapi_if_material=>ty_read_response.
    IF iv_action <> `read`.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Operation not available'.
    ENDIF.
    zapi_cl_json=>parse( EXPORTING iv_json = iv_data
                         CHANGING  cs_data = ls_read ).
    ls_material = backend->read( ls_read ).
    result = zapi_cl_json=>stringify( ls_material ).
  ENDMETHOD.
ENDCLASS.
