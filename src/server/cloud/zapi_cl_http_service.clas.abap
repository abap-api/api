"! Bind a concrete subclass. Supply a batch executor with application authorization checks.
CLASS zapi_cl_http_service DEFINITION PUBLIC ABSTRACT CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_service_extension.
  PROTECTED SECTION.
    METHODS authorized_backend ABSTRACT RETURNING VALUE(result) TYPE REF TO zapi_if_batch.
ENDCLASS.

CLASS zapi_cl_http_service IMPLEMENTATION.
  METHOD if_http_service_extension~handle_request.
    response->set_header_field( i_name = 'Cache-Control' i_value = 'no-store' ).
    IF request->get_method( ) <> 'POST'.
      response->set_status( i_code = 405 i_reason = 'POST required' ).
      RETURN.
    ENDIF.
    DATA(mime) = to_lower( request->get_header_field( i_name = 'content-type' ) ).
    IF mime <> 'application/json' AND mime <> 'application/json; charset=utf-8'.
      response->set_status( i_code = 415 i_reason = 'JSON required' ).
      RETURN.
    ENDIF.
    DATA(backend) = authorized_backend( ).
    IF backend IS NOT BOUND.
      response->set_status( i_code = 403 i_reason = 'Forbidden' ).
      RETURN.
    ENDIF.
    DATA(reply) = zapi_cl_dispatch=>dispatch( iv_body = request->get_text( ) io_executor = backend ).
    response->set_header_field( i_name = 'Content-Type' i_value = 'application/json; charset=utf-8' ).
    response->set_text( reply ).
    response->set_status( i_code = 200 i_reason = 'OK' ).
  ENDMETHOD.
ENDCLASS.
