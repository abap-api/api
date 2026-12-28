"! Serves the handling unit API of a backend to remote callers.
CLASS zapi_cl_hu_handler DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_handler.
    "! @parameter io_backend | Chosen by the server for the authenticated caller
    METHODS constructor
      IMPORTING io_backend TYPE REF TO zapi_if_hu.
  PRIVATE SECTION.
    DATA backend TYPE REF TO zapi_if_hu.
ENDCLASS.

CLASS zapi_cl_hu_handler IMPLEMENTATION.
  METHOD constructor.
    backend = io_backend.
  ENDMETHOD.

  METHOD zapi_if_handler~is_write.
    IF iv_action <> `create` AND iv_action <> `pack`.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Operation not available'.
    ENDIF.
    result = abap_true.
  ENDMETHOD.

  METHOD zapi_if_handler~run.
    DATA ls_create TYPE zapi_if_hu=>ty_create_request.
    DATA ls_created TYPE zapi_if_hu=>ty_create_response.
    DATA ls_pack TYPE zapi_if_hu=>ty_pack_request.
    DATA ls_packed TYPE zapi_if_hu=>ty_pack_response.
    CASE iv_action.
      WHEN `create`.
        zapi_cl_json=>parse( EXPORTING iv_json = iv_data
                             CHANGING  cs_data = ls_create ).
        ls_created = backend->create( ls_create ).
        result = zapi_cl_json=>stringify( ls_created ).
      WHEN `pack`.
        zapi_cl_json=>parse( EXPORTING iv_json = iv_data
                             CHANGING  cs_data = ls_pack ).
        ls_packed = backend->pack( ls_pack ).
        result = zapi_cl_json=>stringify( ls_packed ).
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = 'Operation not available'.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
