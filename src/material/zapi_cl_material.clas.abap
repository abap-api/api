"! Where to get the material API: on this system, from a mock or from a server.
CLASS zapi_cl_material DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Reads the tables of this system, with the authorizations of the user.
    CLASS-METHODS embedded
      RETURNING VALUE(result) TYPE REF TO zapi_if_material.
    "! Two fixed materials, 4711 and 4712, with stock in plants 1000 and 2000.
    CLASS-METHODS mock
      RETURNING VALUE(result) TYPE REF TO zapi_if_material.
    "! Calls a server through a transport, one request per call.
    CLASS-METHODS remote
      IMPORTING io_transport  TYPE REF TO zapi_if_transport
      RETURNING VALUE(result) TYPE REF TO zapi_if_material.
    "! The mock behind the JSON protocol, without a network.
    CLASS-METHODS loopback
      RETURNING VALUE(result) TYPE REF TO zapi_if_material.
ENDCLASS.

CLASS zapi_cl_material IMPLEMENTATION.
  METHOD embedded.
    CREATE OBJECT result TYPE zapi_cl_material_embedded.
  ENDMETHOD.

  METHOD mock.
    CREATE OBJECT result TYPE zapi_cl_material_mock.
  ENDMETHOD.

  METHOD remote.
    CREATE OBJECT result TYPE zapi_cl_material_remote
      EXPORTING
        io_transport = io_transport.
  ENDMETHOD.

  METHOD loopback.
    DATA lo_transport TYPE REF TO zapi_cl_loopback.
    DATA lo_handler TYPE REF TO zapi_cl_material_handler.
    CREATE OBJECT lo_transport.
    CREATE OBJECT lo_handler
      EXPORTING
        io_backend = mock( ).
    lo_transport->dispatch->register( iv_object  = `material`
                                      io_handler = lo_handler ).
    result = remote( lo_transport ).
  ENDMETHOD.
ENDCLASS.
