"! The unit of work of a write request on this system. The request id is claimed in
"! table ZAPI_REQUEST inside the LUW and committed together with the posting, so a
"! repeated id finds the answer of the first attempt or nothing at all.
CLASS zapi_cl_luw DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_luw.
ENDCLASS.

CLASS zapi_cl_luw IMPLEMENTATION.
  METHOD zapi_if_luw~claim.
    DATA ls_request TYPE zapi_request.
    SELECT SINGLE * FROM zapi_request INTO ls_request WHERE request_id = iv_request_id.
    IF sy-subrc <> 0.
      CLEAR ls_request.
      ls_request-request_id = iv_request_id.
      ls_request-api_operation = iv_operation.
      ls_request-user_name = sy-uname.
      GET TIME STAMP FIELD ls_request-created_at.
      INSERT zapi_request FROM ls_request.
      IF sy-subrc = 0.
        RETURN.
      ENDIF.
      SELECT SINGLE * FROM zapi_request INTO ls_request WHERE request_id = iv_request_id.
    ENDIF.
    IF sy-subrc <> 0 OR ls_request-user_name <> sy-uname
        OR ls_request-api_operation <> iv_operation OR ls_request-answer_json IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id is in use by another request'.
    ENDIF.
    result = ls_request-answer_json.
  ENDMETHOD.

  METHOD zapi_if_luw~commit.
    DATA ls_return TYPE bapiret2.
    UPDATE zapi_request SET answer_json = iv_answer WHERE request_id = iv_request_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id was not claimed'.
    ENDIF.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait   = 'X'
      IMPORTING
        return = ls_return.
    IF ls_return-type CA 'EAX'.
      RAISE EXCEPTION TYPE zapi_cx_unknown
        EXPORTING
          iv_text       = 'The commit reported an error'
          iv_request_id = iv_request_id.
    ENDIF.
  ENDMETHOD.

  METHOD zapi_if_luw~rollback.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
  ENDMETHOD.
ENDCLASS.
