"! Carries one request to a server: one JSON POST per call.
INTERFACE zapi_if_transport PUBLIC.
  "! @parameter ev_error | Set when no answer with HTTP 200 arrived
  METHODS post
    IMPORTING iv_body  TYPE string
    EXPORTING ev_body  TYPE string
              ev_error TYPE string.
ENDINTERFACE.
