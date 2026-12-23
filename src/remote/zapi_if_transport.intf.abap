"! One JSON POST per transaction. Return communication failures in ev_error.
INTERFACE zapi_if_transport PUBLIC.
  METHODS post
    IMPORTING iv_body TYPE string
    EXPORTING ev_body TYPE string
              ev_error TYPE string.
ENDINTERFACE.
