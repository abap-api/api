"! Exercise the remote protocol locally, without a network or SAP destination.
CLASS zapi_cl_hu_loopback DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_transport.
    METHODS constructor.
    DATA backend TYPE REF TO zapi_cl_mock_hu READ-ONLY.
    DATA requests TYPE i READ-ONLY.
ENDCLASS.

CLASS zapi_cl_hu_loopback IMPLEMENTATION.
  METHOD constructor.
    CREATE OBJECT backend.
  ENDMETHOD.

  METHOD zapi_if_transport~post.
    CLEAR ev_error.
    requests = requests + 1.
    ev_body = zapi_cl_dispatch_hu=>dispatch( iv_body = iv_body io_executor = backend ).
  ENDMETHOD.
ENDCLASS.
