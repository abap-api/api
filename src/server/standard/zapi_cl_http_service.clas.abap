"! Bind a concrete subclass. Supply a batch executor with application authorization checks.
CLASS zapi_cl_http_service DEFINITION PUBLIC ABSTRACT CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_extension.
  PROTECTED SECTION.
    METHODS authorized_backend ABSTRACT RETURNING VALUE(result) TYPE REF TO zapi_if_batch.
ENDCLASS.

CLASS zapi_cl_http_service IMPLEMENTATION.
  METHOD if_http_extension~handle_request.
    DATA backend TYPE REF TO zapi_if_batch.
    DATA body TYPE string.
    DATA reply TYPE string.
    DATA mime TYPE string.
    server->response->set_header_field( name = 'Cache-Control' value = 'no-store' ).
    IF server->request->get_method( ) <> 'POST'.
      server->response->set_status( code = 405 reason = 'POST required' ).
      RETURN.
    ENDIF.
    mime = server->request->get_header_field( 'content-type' ).
    TRANSLATE mime TO LOWER CASE.
    IF mime <> 'application/json' AND mime <> 'application/json; charset=utf-8'.
      server->response->set_status( code = 415 reason = 'JSON required' ).
      RETURN.
    ENDIF.
    backend = authorized_backend( ).
    IF backend IS NOT BOUND.
      server->response->set_status( code = 403 reason = 'Forbidden' ).
      RETURN.
    ENDIF.
    body = server->request->get_cdata( ).
    reply = zapi_cl_dispatch=>dispatch( iv_body = body io_executor = backend ).
    server->response->set_content_type( 'application/json; charset=utf-8' ).
    server->response->set_cdata( reply ).
    server->response->set_status( code = 200 reason = 'OK' ).
  ENDMETHOD.
ENDCLASS.
