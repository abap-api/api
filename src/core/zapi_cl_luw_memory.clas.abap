"! A unit of work without a database, for mocks and tests: it keeps the answers
"! of committed requests in memory and counts commits and rollbacks.
CLASS zapi_cl_luw_memory DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_luw.
    DATA commits TYPE i READ-ONLY.
    DATA rollbacks TYPE i READ-ONLY.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_record,
        request_id TYPE zapi_if_types=>ty_request_id,
        operation  TYPE string,
        answer     TYPE string,
      END OF ty_record.
    DATA records TYPE STANDARD TABLE OF ty_record WITH DEFAULT KEY.
ENDCLASS.

CLASS zapi_cl_luw_memory IMPLEMENTATION.
  METHOD zapi_if_luw~claim.
    DATA ls_record TYPE ty_record.
    READ TABLE records INTO ls_record WITH KEY request_id = iv_request_id.
    IF sy-subrc <> 0.
      ls_record-request_id = iv_request_id.
      ls_record-operation = iv_operation.
      APPEND ls_record TO records.
      RETURN.
    ENDIF.
    IF ls_record-operation <> iv_operation OR ls_record-answer IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id is in use by another request'.
    ENDIF.
    result = ls_record-answer.
  ENDMETHOD.

  METHOD zapi_if_luw~commit.
    FIELD-SYMBOLS <ls_record> TYPE ty_record.
    READ TABLE records ASSIGNING <ls_record> WITH KEY request_id = iv_request_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id was not claimed'.
    ENDIF.
    <ls_record>-answer = iv_answer.
    commits = commits + 1.
  ENDMETHOD.

  METHOD zapi_if_luw~rollback.
    DELETE records WHERE answer IS INITIAL.
    rollbacks = rollbacks + 1.
  ENDMETHOD.
ENDCLASS.
