"! Where to get the handling unit API: on this system, from a mock or from a server.
CLASS zapi_cl_hu DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Calls the SAP modules of this system. It never commits: the caller owns the LUW.
    CLASS-METHODS embedded
      RETURNING VALUE(result) TYPE REF TO zapi_if_hu.
    "! Keeps handling units in memory, each instance its own.
    CLASS-METHODS mock
      RETURNING VALUE(result) TYPE REF TO zapi_if_hu.
    "! Calls a server through a transport, one request per call.
    CLASS-METHODS remote
      IMPORTING io_transport  TYPE REF TO zapi_if_transport
      RETURNING VALUE(result) TYPE REF TO zapi_if_hu.
    "! The mock behind the JSON protocol, without a network.
    CLASS-METHODS loopback
      RETURNING VALUE(result) TYPE REF TO zapi_if_hu.
ENDCLASS.

CLASS zapi_cl_hu IMPLEMENTATION.
  METHOD embedded.
    CREATE OBJECT result TYPE zapi_cl_hu_embedded.
  ENDMETHOD.

  METHOD mock.
    CREATE OBJECT result TYPE zapi_cl_hu_mock.
  ENDMETHOD.

  METHOD remote.
    CREATE OBJECT result TYPE zapi_cl_hu_remote
      EXPORTING
        io_transport = io_transport.
  ENDMETHOD.

  METHOD loopback.
    DATA lo_transport TYPE REF TO zapi_cl_loopback.
    DATA lo_handler TYPE REF TO zapi_cl_hu_handler.
    CREATE OBJECT lo_transport.
    CREATE OBJECT lo_handler
      EXPORTING
        io_backend = mock( ).
    lo_transport->dispatch->register( iv_object  = `hu`
                                      io_handler = lo_handler ).
    result = remote( lo_transport ).
  ENDMETHOD.
ENDCLASS.
