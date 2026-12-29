"! No valid answer arrived: the request may or may not have been executed.
"! Repeat the call with request_id. The server answers a repeated id from its record
"! and executes nothing twice.
CLASS zapi_cx_unknown DEFINITION PUBLIC INHERITING FROM cx_static_check CREATE PUBLIC.
  PUBLIC SECTION.
    DATA request_id TYPE zapi_if_types=>ty_request_id READ-ONLY.
    DATA text TYPE string READ-ONLY.
    METHODS constructor
      IMPORTING iv_text       TYPE csequence OPTIONAL
                iv_request_id TYPE zapi_if_types=>ty_request_id OPTIONAL
                previous      TYPE REF TO cx_root OPTIONAL.
    METHODS if_message~get_text REDEFINITION.
ENDCLASS.

CLASS zapi_cx_unknown IMPLEMENTATION.
  METHOD constructor.
    super->constructor( previous = previous ).
    request_id = iv_request_id.
    text = iv_text.
    IF text IS INITIAL.
      text = 'Outcome unknown'.
    ENDIF.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = text.
  ENDMETHOD.
ENDCLASS.
