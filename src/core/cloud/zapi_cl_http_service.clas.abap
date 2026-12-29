"! The HTTP service of the API. Create a subclass, register in it the business objects
"! the authenticated caller may use, and bind it to an HTTP service.
CLASS zapi_cl_http_service DEFINITION PUBLIC ABSTRACT CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_service_extension.
  PROTECTED SECTION.
    "! Check the authorizations of the caller and register one handler per business
    "! object it may use, each with a backend chosen here. Never take a class, a
    "! destination or a backend from the request. What is not registered cannot be called.
    METHODS register ABSTRACT
      IMPORTING io_dispatch TYPE REF TO zapi_cl_dispatch.
ENDCLASS.

CLASS zapi_cl_http_service IMPLEMENTATION.
  METHOD if_http_service_extension~handle_request.
    DATA lo_luw TYPE REF TO zapi_cl_luw.
    DATA lo_dispatch TYPE REF TO zapi_cl_dispatch.
    DATA lv_reply TYPE string.
    DATA lv_mime TYPE string.
    response->set_header_field( i_name  = 'Cache-Control'
                                i_value = 'no-store' ).
    IF request->get_method( ) <> 'POST'.
      response->set_status( i_code   = 405
                            i_reason = 'POST required' ).
      RETURN.
    ENDIF.
    lv_mime = to_lower( request->get_header_field( i_name = 'content-type' ) ).
    IF lv_mime NP 'application/json*'.
      response->set_status( i_code   = 415
                            i_reason = 'JSON required' ).
      RETURN.
    ENDIF.
    CREATE OBJECT lo_luw.
    CREATE OBJECT lo_dispatch
      EXPORTING
        io_luw = lo_luw.
    register( lo_dispatch ).
    lv_reply = lo_dispatch->run( request->get_text( ) ).
    response->set_header_field( i_name  = 'Content-Type'
                                i_value = 'application/json; charset=utf-8' ).
    response->set_text( lv_reply ).
    response->set_status( i_code   = 200
                          i_reason = 'OK' ).
  ENDMETHOD.
ENDCLASS.
