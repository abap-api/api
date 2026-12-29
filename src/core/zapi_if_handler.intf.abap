"! The server side of one business object: maps JSON to the calls of its interface.
INTERFACE zapi_if_handler PUBLIC.
  "! Whether an action changes data. Raises for an action the object does not have.
  METHODS is_write
    IMPORTING iv_action     TYPE string
    RETURNING VALUE(result) TYPE abap_bool
    RAISING   zapi_cx_error.
  "! Runs one action. iv_data and the result are the JSON of its request and response.
  METHODS run
    IMPORTING iv_action     TYPE string
              iv_data       TYPE string
    RETURNING VALUE(result) TYPE string
    RAISING   zapi_cx_error
              zapi_cx_unknown.
ENDINTERFACE.
