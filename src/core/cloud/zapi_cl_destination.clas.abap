"! BTP destination or S/4 communication arrangement with a configured endpoint.
CLASS zapi_cl_destination DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_transport.
    METHODS constructor IMPORTING iv_name TYPE string iv_service TYPE string OPTIONAL.
  PRIVATE SECTION.
    DATA name TYPE string.
    DATA service TYPE string.
ENDCLASS.

CLASS zapi_cl_destination IMPLEMENTATION.
  METHOD constructor.
    name = iv_name.
    service = iv_service.
  ENDMETHOD.

  METHOD zapi_if_transport~post.
    DATA client TYPE REF TO if_web_http_client.
    DATA dest TYPE REF TO if_http_destination.
    CLEAR ev_body.
    ev_error = 'HTTP destination unavailable'.
    IF name IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        IF service IS INITIAL.
          dest = cl_http_destination_provider=>create_by_cloud_destination(
            i_name = name i_authn_mode = if_a4c_cp_service=>service_specific ).
        ELSE.
          dest = cl_http_destination_provider=>create_by_comm_arrangement(
            comm_scenario = CONV #( name ) service_id = CONV #( service ) ).
        ENDIF.
        client = cl_web_http_client_manager=>create_by_http_destination( dest ).
        DATA(request) = client->get_http_request( ).
        request->set_header_field( i_name = 'Content-Type' i_value = 'application/json; charset=utf-8' ).
        request->set_text( iv_body ).
        ev_error = 'HTTP exchange failed. The outcome is unknown'.
        DATA(response) = client->execute( i_method = if_web_http_client=>post i_timeout = 60 ).
        DATA(status) = response->get_status( ).
        IF status-code = 200.
          ev_body = response->get_text( ).
          CLEAR ev_error.
        ELSE.
          ev_error = |HTTP { status-code }. The outcome is unknown|.
        ENDIF.
      CATCH cx_root.
        CLEAR ev_body.
    ENDTRY.
    IF client IS BOUND.
      TRY.
          client->close( ).
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
