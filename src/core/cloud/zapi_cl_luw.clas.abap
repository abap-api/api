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
    DATA lv_user TYPE zapi_request-user_name.
    lv_user = cl_abap_context_info=>get_user_technical_name( ).
    SELECT SINGLE * FROM zapi_request WHERE request_id = @iv_request_id INTO @ls_request.
    IF sy-subrc <> 0.
      CLEAR ls_request.
      ls_request-request_id = iv_request_id.
      ls_request-api_operation = iv_operation.
      ls_request-user_name = lv_user.
      GET TIME STAMP FIELD ls_request-created_at.
      INSERT zapi_request FROM @ls_request.
      IF sy-subrc = 0.
        RETURN.
      ENDIF.
      SELECT SINGLE * FROM zapi_request WHERE request_id = @iv_request_id INTO @ls_request.
    ENDIF.
    IF sy-subrc <> 0 OR ls_request-user_name <> lv_user
        OR ls_request-api_operation <> iv_operation OR ls_request-answer_json IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id is in use by another request'.
    ENDIF.
    result = ls_request-answer_json.
  ENDMETHOD.

  METHOD zapi_if_luw~commit.
    UPDATE zapi_request SET answer_json = @iv_answer WHERE request_id = @iv_request_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The request id was not claimed'.
    ENDIF.
    COMMIT WORK AND WAIT.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_unknown
        EXPORTING
          iv_text       = 'The commit reported an error'
          iv_request_id = iv_request_id.
    ENDIF.
  ENDMETHOD.

  METHOD zapi_if_luw~rollback.
    ROLLBACK WORK.
  ENDMETHOD.
ENDCLASS.
