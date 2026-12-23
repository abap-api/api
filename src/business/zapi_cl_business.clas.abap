CLASS zapi_cl_business DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS remote
      IMPORTING io_transport TYPE REF TO zapi_if_transport
      RETURNING VALUE(result) TYPE REF TO zapi_if_business.
    CLASS-METHODS mock RETURNING VALUE(result) TYPE REF TO zapi_if_business.
ENDCLASS.

CLASS zapi_cl_business IMPLEMENTATION.
  METHOD remote.
    DATA executor TYPE REF TO zapi_cl_remote_hu.
    CREATE OBJECT executor EXPORTING io_transport = io_transport.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = executor.
  ENDMETHOD.

  METHOD mock.
    DATA executor TYPE REF TO zapi_cl_mock_hu.
    CREATE OBJECT executor.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = executor.
  ENDMETHOD.
ENDCLASS.
