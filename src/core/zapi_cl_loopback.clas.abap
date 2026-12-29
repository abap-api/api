"! A transport without a network: it hands the request to a dispatcher in memory.
"! For tests and for trying the protocol with a mock behind it.
CLASS zapi_cl_loopback DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_transport.
    DATA dispatch TYPE REF TO zapi_cl_dispatch READ-ONLY.
    DATA luw TYPE REF TO zapi_cl_luw_memory READ-ONLY.
    DATA requests TYPE i READ-ONLY.
    DATA last_body TYPE string READ-ONLY.
    DATA last_answer TYPE string READ-ONLY.
    METHODS constructor.
    "! The next request is executed, but its answer does not arrive.
    METHODS lose_next_answer.
  PRIVATE SECTION.
    DATA lose TYPE abap_bool.
ENDCLASS.

CLASS zapi_cl_loopback IMPLEMENTATION.
  METHOD constructor.
    CREATE OBJECT luw.
    CREATE OBJECT dispatch
      EXPORTING
        io_luw = luw.
  ENDMETHOD.

  METHOD lose_next_answer.
    lose = abap_true.
  ENDMETHOD.

  METHOD zapi_if_transport~post.
    CLEAR: ev_body, ev_error.
    requests = requests + 1.
    last_body = iv_body.
    last_answer = dispatch->run( iv_body ).
    IF lose = abap_true.
      lose = abap_false.
      ev_error = 'The answer was lost'.
    ELSE.
      ev_body = last_answer.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
