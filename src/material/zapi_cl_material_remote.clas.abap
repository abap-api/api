"! The material API of a server.
CLASS zapi_cl_material_remote DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_material.
    METHODS constructor
      IMPORTING io_transport TYPE REF TO zapi_if_transport.
  PRIVATE SECTION.
    DATA remote TYPE REF TO zapi_cl_remote.
ENDCLASS.

CLASS zapi_cl_material_remote IMPLEMENTATION.
  METHOD constructor.
    CREATE OBJECT remote
      EXPORTING
        io_transport = io_transport.
  ENDMETHOD.

  METHOD zapi_if_material~read.
    remote->call( EXPORTING iv_operation = `material.read`
                            is_request   = is_request
                  CHANGING  cs_response  = rs_response ).
  ENDMETHOD.
ENDCLASS.
