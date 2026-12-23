CLASS zapi_cl_business DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS mock RETURNING VALUE(result) TYPE REF TO zapi_if_business.
ENDCLASS.

CLASS zapi_cl_business IMPLEMENTATION.
  METHOD mock.
    DATA executor TYPE REF TO zapi_cl_mock_hu.
    CREATE OBJECT executor.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = executor.
  ENDMETHOD.
ENDCLASS.
