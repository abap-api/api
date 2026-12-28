"! The ICF handler of the API. Create a subclass, register in it the business objects
"! the authenticated caller may use, and bind it to an ICF service with logon.
CLASS zapi_cl_http_service DEFINITION PUBLIC ABSTRACT CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_extension.
  PROTECTED SECTION.
    "! Check the authorizations of the caller and register one handler per business
    "! object it may use, each with a backend chosen here. Never take a class, a
    "! destination or a backend from the request. What is not registered cannot be called.
    METHODS register ABSTRACT
      IMPORTING io_dispatch TYPE REF TO zapi_cl_dispatch.
ENDCLASS.

CLASS zapi_cl_http_service IMPLEMENTATION.
  METHOD if_http_extension~handle_request.
    DATA lo_luw TYPE REF TO zapi_cl_luw.
    DATA lo_dispatch TYPE REF TO zapi_cl_dispatch.
    DATA lv_body TYPE string.
    DATA lv_reply TYPE string.
    DATA lv_mime TYPE string.
    server->response->set_header_field( name  = 'Cache-Control'
                                        value = 'no-store' ).
    IF server->request->get_method( ) <> 'POST'.
      server->response->set_status( code   = 405
                                    reason = 'POST required' ).
      RETURN.
    ENDIF.
    lv_mime = server->request->get_header_field( 'content-type' ).
    TRANSLATE lv_mime TO LOWER CASE.
    IF lv_mime NP 'application/json*'.
      server->response->set_status( code   = 415
                                    reason = 'JSON required' ).
      RETURN.
    ENDIF.
    CREATE OBJECT lo_luw.
    CREATE OBJECT lo_dispatch
      EXPORTING
        io_luw = lo_luw.
    register( lo_dispatch ).
    lv_body = server->request->get_cdata( ).
    lv_reply = lo_dispatch->run( lv_body ).
    server->response->set_content_type( 'application/json; charset=utf-8' ).
    server->response->set_cdata( lv_reply ).
    server->response->set_status( code   = 200
                                  reason = 'OK' ).
  ENDMETHOD.
ENDCLASS.
