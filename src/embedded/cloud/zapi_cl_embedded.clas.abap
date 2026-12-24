"! A Cloud installation can be BTP without a local S/4 system.
CLASS zapi_cl_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_batch.
ENDCLASS.

CLASS zapi_cl_embedded IMPLEMENTATION.
  METHOD zapi_if_batch~execute.
    CLEAR et_replies.
    ev_error = 'Supply a released S/4 batch implementation to embedded or configure a destination'.
  ENDMETHOD.
ENDCLASS.
