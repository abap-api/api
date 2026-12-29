"! The unit of work of one write request on the server, with the record that
"! makes a repeated request safe.
INTERFACE zapi_if_luw PUBLIC.
  "! Claims a request id inside the current unit of work.
  "! @parameter result | The recorded answer if the id was committed before, else empty
  "! @raising zapi_cx_error | The id belongs to another request or user
  METHODS claim
    IMPORTING iv_request_id TYPE zapi_if_types=>ty_request_id
              iv_operation  TYPE string
    RETURNING VALUE(result) TYPE string
    RAISING   zapi_cx_error.
  "! Records the answer under the id and commits both together.
  METHODS commit
    IMPORTING iv_request_id TYPE zapi_if_types=>ty_request_id
              iv_answer     TYPE string
    RAISING   zapi_cx_error
              zapi_cx_unknown.
  "! Discards everything since the claim, the claim included.
  METHODS rollback.
ENDINTERFACE.
