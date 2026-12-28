"! The handling unit API of a server.
CLASS zapi_cl_hu_remote DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu.
    METHODS constructor
      IMPORTING io_transport TYPE REF TO zapi_if_transport.
  PRIVATE SECTION.
    DATA remote TYPE REF TO zapi_cl_remote.
ENDCLASS.

CLASS zapi_cl_hu_remote IMPLEMENTATION.
  METHOD constructor.
    CREATE OBJECT remote
      EXPORTING
        io_transport = io_transport.
  ENDMETHOD.

  METHOD zapi_if_hu~create.
    remote->call( EXPORTING iv_operation  = `hu.create`
                            iv_write      = abap_true
                            iv_request_id = iv_request_id
                            is_request    = is_request
                  CHANGING  cs_response   = rs_response ).
  ENDMETHOD.

  METHOD zapi_if_hu~pack.
    remote->call( EXPORTING iv_operation  = `hu.pack`
                            iv_write      = abap_true
                            iv_request_id = iv_request_id
                            is_request    = is_request
                  CHANGING  cs_response   = rs_response ).
  ENDMETHOD.
ENDCLASS.
