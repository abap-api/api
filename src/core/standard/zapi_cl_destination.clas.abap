"! SM59 destination with an HTTPS endpoint including the service path.
CLASS zapi_cl_destination DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_transport.
    METHODS constructor IMPORTING iv_name TYPE string.
  PRIVATE SECTION.
    DATA name TYPE string.
ENDCLASS.

CLASS zapi_cl_destination IMPLEMENTATION.
  METHOD constructor.
    name = iv_name.
  ENDMETHOD.

  METHOD zapi_if_transport~post.
    DATA client TYPE REF TO if_http_client.
    DATA dest TYPE rfcdest.
    DATA code TYPE i.
    CLEAR ev_body.
    ev_error = 'Invalid SM59 destination'.
    IF name IS INITIAL OR strlen( name ) > 32.
      RETURN.
    ENDIF.
    dest = name.
    CALL METHOD cl_http_client=>create_by_destination
      EXPORTING destination = dest
      IMPORTING client = client
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0 OR client IS NOT BOUND.
      RETURN.
    ENDIF.
    ev_error = 'HTTP exchange failed. The outcome is unknown'.
    TRY.
        client->propertytype_logon_popup = if_http_client=>co_disabled.
        client->propertytype_redirect = if_http_client=>co_disabled.
        client->request->set_method( 'POST' ).
        client->request->set_content_type( 'application/json; charset=utf-8' ).
        client->request->set_cdata( iv_body ).
        CALL METHOD client->send EXPORTING timeout = 60 EXCEPTIONS OTHERS = 1.
        IF sy-subrc = 0.
          CALL METHOD client->receive EXCEPTIONS OTHERS = 1.
          IF sy-subrc = 0.
            client->response->get_status( IMPORTING code = code ).
            IF code = 200.
              ev_body = client->response->get_cdata( ).
              CLEAR ev_error.
            ELSE.
              ev_error = |HTTP { code }. The outcome is unknown|.
            ENDIF.
          ENDIF.
        ENDIF.
      CATCH cx_root.
        CLEAR ev_body.
    ENDTRY.
    CALL METHOD client->close EXCEPTIONS OTHERS = 1.
  ENDMETHOD.
ENDCLASS.
