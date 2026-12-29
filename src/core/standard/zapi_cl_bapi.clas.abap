"! What every call of an SAP module needs: its messages as an exception, and
"! material numbers in the format of the system.
CLASS zapi_cl_bapi DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES ty_return TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.
    "! Raises if the return table of a BAPI holds a message of type E, A or X.
    CLASS-METHODS check
      IMPORTING it_return TYPE ty_return
      RAISING   zapi_cx_error.
    "! Raises with the message a function module left in the system fields.
    CLASS-METHODS raise_sy
      RAISING zapi_cx_error.
    "! A material number as the database holds it (CONVERSION_EXIT_MATN1_INPUT).
    CLASS-METHODS matnr_in
      IMPORTING iv_matnr      TYPE zapi_if_types=>ty_matnr
      RETURNING VALUE(result) TYPE matnr
      RAISING   zapi_cx_error.
    "! Fills the material field of a BAPI structure: the long field where the
    "! structure has one (S/4HANA), else the short one.
    CLASS-METHODS set_material
      IMPORTING iv_matnr TYPE zapi_if_types=>ty_matnr
                iv_field TYPE string DEFAULT `MATERIAL`
      CHANGING  cs_data  TYPE any
      RAISING   zapi_cx_error.
ENDCLASS.

CLASS zapi_cl_bapi IMPLEMENTATION.
  METHOD check.
    DATA ls_return TYPE bapiret2.
    DATA ls_message TYPE zapi_if_types=>ty_message.
    DATA lt_messages TYPE zapi_if_types=>ty_messages.
    DATA lv_failed TYPE abap_bool.
    LOOP AT it_return INTO ls_return.
      CLEAR ls_message.
      ls_message-type = ls_return-type.
      ls_message-id = ls_return-id.
      ls_message-number = ls_return-number.
      ls_message-text = ls_return-message.
      ls_message-v1 = ls_return-message_v1.
      ls_message-v2 = ls_return-message_v2.
      ls_message-v3 = ls_return-message_v3.
      ls_message-v4 = ls_return-message_v4.
      IF ls_message-text IS INITIAL.
        ls_message-text = |Message { ls_return-id } { ls_return-number }|.
      ENDIF.
      IF ls_return-type CA 'EAX'.
        lv_failed = abap_true.
      ENDIF.
      APPEND ls_message TO lt_messages.
    ENDLOOP.
    IF lv_failed = abap_true.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          it_messages = lt_messages.
    ENDIF.
  ENDMETHOD.

  METHOD raise_sy.
    DATA ls_message TYPE zapi_if_types=>ty_message.
    DATA lt_messages TYPE zapi_if_types=>ty_messages.
    ls_message-type = 'E'.
    ls_message-id = sy-msgid.
    ls_message-number = sy-msgno.
    ls_message-v1 = sy-msgv1.
    ls_message-v2 = sy-msgv2.
    ls_message-v3 = sy-msgv3.
    ls_message-v4 = sy-msgv4.
    IF sy-msgid IS INITIAL.
      ls_message-text = 'The SAP module failed'.
    ELSE.
      MESSAGE ID sy-msgid TYPE 'E' NUMBER sy-msgno
        WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 INTO ls_message-text.
    ENDIF.
    APPEND ls_message TO lt_messages.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        it_messages = lt_messages.
  ENDMETHOD.

  METHOD matnr_in.
    IF iv_matnr IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Material number required'.
    ENDIF.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = iv_matnr
      IMPORTING
        output = result
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Invalid material number'.
    ENDIF.
  ENDMETHOD.

  METHOD set_material.
    DATA lv_matnr TYPE matnr.
    DATA lv_long TYPE string.
    FIELD-SYMBOLS <lv_field> TYPE any.
    lv_matnr = matnr_in( iv_matnr ).
    CONCATENATE iv_field '_LONG' INTO lv_long.
    ASSIGN COMPONENT lv_long OF STRUCTURE cs_data TO <lv_field>.
    IF <lv_field> IS NOT ASSIGNED.
      ASSIGN COMPONENT iv_field OF STRUCTURE cs_data TO <lv_field>.
    ENDIF.
    IF <lv_field> IS NOT ASSIGNED.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The SAP structure has no material field'.
    ENDIF.
    <lv_field> = lv_matnr.
  ENDMETHOD.
ENDCLASS.
