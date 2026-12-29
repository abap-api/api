"! A request failed. messages holds every message of the backend, the first error first.
"! A caller that owns the LUW rolls it back: a failed write may have changed buffers.
CLASS zapi_cx_error DEFINITION PUBLIC INHERITING FROM cx_static_check CREATE PUBLIC.
  PUBLIC SECTION.
    DATA messages TYPE zapi_if_types=>ty_messages READ-ONLY.
    METHODS constructor
      IMPORTING iv_text     TYPE csequence OPTIONAL
                it_messages TYPE zapi_if_types=>ty_messages OPTIONAL
                previous    TYPE REF TO cx_root OPTIONAL.
    METHODS if_message~get_text REDEFINITION.
ENDCLASS.

CLASS zapi_cx_error IMPLEMENTATION.
  METHOD constructor.
    DATA ls_message TYPE zapi_if_types=>ty_message.
    super->constructor( previous = previous ).
    messages = it_messages.
    IF iv_text IS NOT INITIAL.
      ls_message-type = 'E'.
      ls_message-text = iv_text.
      INSERT ls_message INTO messages INDEX 1.
    ENDIF.
  ENDMETHOD.

  METHOD if_message~get_text.
    DATA ls_message TYPE zapi_if_types=>ty_message.
    LOOP AT messages INTO ls_message WHERE type CA 'EAX'.
      result = ls_message-text.
      RETURN.
    ENDLOOP.
    READ TABLE messages INTO ls_message INDEX 1.
    IF sy-subrc = 0.
      result = ls_message-text.
    ELSE.
      result = 'Request failed'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
