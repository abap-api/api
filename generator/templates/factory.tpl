CLASS zapi_cl_business DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS embedded
      IMPORTING io_backend TYPE REF TO zapi_if_batch OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zapi_if_business.
    CLASS-METHODS destination
      IMPORTING iv_name TYPE string
      RETURNING VALUE(result) TYPE REF TO zapi_if_business.
    CLASS-METHODS remote
      IMPORTING io_transport TYPE REF TO zapi_if_transport
      RETURNING VALUE(result) TYPE REF TO zapi_if_business.
    CLASS-METHODS mock RETURNING VALUE(result) TYPE REF TO zapi_if_business.
ENDCLASS.

CLASS zapi_cl_business IMPLEMENTATION.
  METHOD embedded.
    DATA backend TYPE REF TO zapi_if_batch.
    IF io_backend IS SUPPLIED.
      backend = io_backend.
    ELSE.
      CREATE OBJECT backend TYPE zapi_cl_embedded.
    ENDIF.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = backend.
  ENDMETHOD.

  METHOD destination.
    DATA client TYPE REF TO zapi_cl_destination.
    CREATE OBJECT client EXPORTING iv_name = iv_name.
    result = remote( client ).
  ENDMETHOD.

  METHOD remote.
    DATA executor TYPE REF TO zapi_cl_remote.
    CREATE OBJECT executor EXPORTING io_transport = io_transport.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = executor.
  ENDMETHOD.

  METHOD mock.
    DATA executor TYPE REF TO zapi_cl_mock_batch.
    CREATE OBJECT executor.
    CREATE OBJECT result TYPE zapi_cl_session EXPORTING io_executor = executor.
  ENDMETHOD.
ENDCLASS.
