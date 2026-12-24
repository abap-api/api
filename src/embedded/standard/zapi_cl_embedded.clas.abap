"! Owns the entire SAP LUW for a write batch. Use in an isolated unit of work.
CLASS zapi_cl_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_batch.
  PRIVATE SECTION.
    TYPES ty_messages TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.
    METHODS read_material CHANGING op TYPE zapi_if_batch=>ty_mm_mat_read error TYPE string.
    METHODS create_hu CHANGING op TYPE zapi_if_batch=>ty_sd_hu_create error TYPE string.
    METHODS pack CHANGING op TYPE zapi_if_batch=>ty_sd_hu_pack_material error TYPE string.
    METHODS failures IMPORTING messages TYPE ty_messages RETURNING VALUE(error) TYPE string.
ENDCLASS.

CLASS zapi_cl_embedded IMPLEMENTATION.
  METHOD failures.
    DATA msg TYPE bapiret2.
    LOOP AT messages INTO msg.
      IF msg-type CA 'EAX'.
        error = msg-message.
        IF error IS INITIAL.
          error = |SAP message { msg-id } { msg-number }|.
        ENDIF.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_material.
    DATA material TYPE matnr.
    DATA group_id TYPE matkl.
    DATA row TYPE zapi_if_types=>ty_stock.
    DATA stocks TYPE zapi_if_types=>ty_stocks.
    DATA plants TYPE RANGE OF werks_d.
    DATA plant LIKE LINE OF plants.
    IF op-iv_matnr IS INITIAL OR strlen( op-iv_matnr ) > 18.
      error = 'Standard adapter requires a short material number'.
      RETURN.
    ENDIF.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING input = op-iv_matnr
      IMPORTING output = material
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      error = 'Invalid material number'.
      RETURN.
    ENDIF.
    SELECT SINGLE matkl FROM mara INTO group_id WHERE matnr = material.
    IF sy-subrc <> 0.
      error = 'Material unavailable'.
      RETURN.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'M_MATE_WGR' ID 'ACTVT' FIELD '03' ID 'MATKL' FIELD group_id.
    IF sy-subrc <> 0.
      error = 'Material unavailable'.
      RETURN.
    ENDIF.
    IF op-has_werks = abap_true.
      plant-sign = 'I'.
      plant-option = 'EQ'.
      plant-low = op-iv_werks.
      APPEND plant TO plants.
    ENDIF.
    op-out_matnr = op-iv_matnr.
    SELECT SINGLE maktx FROM makt INTO op-out_description WHERE matnr = material AND spras = sy-langu.
    SELECT werks SUM( labst ) FROM mard INTO TABLE stocks
      WHERE matnr = material AND werks IN plants GROUP BY werks.
    LOOP AT stocks INTO row.
      AUTHORITY-CHECK OBJECT 'M_MATE_WRK' ID 'ACTVT' FIELD '03' ID 'WERKS' FIELD row-werks.
      IF sy-subrc = 0.
        APPEND row TO op-out_stocks.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD create_hu.
    DATA proposal TYPE bapihuhdrproposal.
    DATA messages TYPE ty_messages.
    DATA hu_key TYPE exidv.
    IF op-iv_werks IS INITIAL OR op-iv_vhilm IS INITIAL OR strlen( op-iv_vhilm ) > 18.
      error = 'Plant and short packaging material number required'.
      RETURN.
    ENDIF.
    proposal-plant = op-iv_werks.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING input = op-iv_vhilm
      IMPORTING output = proposal-pack_mat
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      error = 'Invalid packaging material'.
      RETURN.
    ENDIF.
    CALL FUNCTION 'BAPI_HU_CREATE'
      EXPORTING headerproposal = proposal
      IMPORTING hukey = hu_key
      TABLES return = messages.
    error = failures( messages ).
    IF error IS INITIAL AND hu_key IS INITIAL.
      error = 'HU creation did not return an external ID'.
    ENDIF.
    op-out_exidv = hu_key.
  ENDMETHOD.

  METHOD pack.
    DATA item TYPE bapihuitmproposal.
    DATA messages TYPE ty_messages.
    IF op-iv_werks IS INITIAL OR op-iv_quantity <= 0 OR op-iv_unit IS INITIAL
       OR op-iv_matnr IS INITIAL OR strlen( op-iv_matnr ) > 18.
      error = 'Plant, short material number, positive quantity and SAP unit required'.
      RETURN.
    ENDIF.
    item-plant = op-iv_werks.
    item-hu_item_type = '1'.
    item-pack_qty = op-iv_quantity.
    item-base_unit_qty = op-iv_unit.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING input = op-iv_matnr
      IMPORTING output = item-material
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      error = 'Invalid material'.
      RETURN.
    ENDIF.
    CALL FUNCTION 'BAPI_HU_PACK'
      EXPORTING hukey = op-iv_exidv itemproposal = item
      TABLES return = messages.
    error = failures( messages ).
  ENDMETHOD.

  METHOD zapi_if_batch~execute.
    DATA op TYPE zapi_if_batch=>ty_operation.
    DATA previous TYPE zapi_if_batch=>ty_operation.
    DATA writing TYPE abap_bool.
    DATA committing TYPE abap_bool.
    DATA status TYPE bapiret2.
    CLEAR: et_replies, ev_error.
    TRY.
        LOOP AT it_operations INTO op.
          zapi_cl_links=>validate( EXPORTING previous = et_replies resolve = abap_true
            IMPORTING error = ev_error CHANGING op = op ).
          IF ev_error IS NOT INITIAL.
            EXIT.
          ENDIF.
          IF writing = abap_false AND ( op-kind = 'sd_hu.create' OR op-kind = 'sd_hu.pack_material' ).
            CALL FUNCTION 'HU_PACKING_REFRESH'.
            writing = abap_true.
          ENDIF.
          CASE op-kind.
            WHEN 'mm_mat.read'.
              read_material( CHANGING op = op-mm_mat_read error = ev_error ).
            WHEN 'sd_hu.create'.
              create_hu( CHANGING op = op-sd_hu_create error = ev_error ).
            WHEN 'sd_hu.pack_material'.
              IF op-sd_hu_pack_material-io_exidv > 0.
                READ TABLE et_replies INDEX op-sd_hu_pack_material-io_exidv INTO previous.
                IF op-sd_hu_pack_material-has_werks = abap_true
                   AND op-sd_hu_pack_material-iv_werks <> previous-sd_hu_create-iv_werks.
                  ev_error = 'Plant does not match HU creation'.
                  EXIT.
                ENDIF.
                op-sd_hu_pack_material-iv_werks = previous-sd_hu_create-iv_werks.
              ENDIF.
              pack( CHANGING op = op-sd_hu_pack_material error = ev_error ).
            WHEN OTHERS.
              ev_error = 'Unsupported Standard ABAP operation'.
          ENDCASE.
          IF ev_error IS NOT INITIAL.
            EXIT.
          ENDIF.
          APPEND op TO et_replies.
        ENDLOOP.
        IF writing = abap_true AND ev_error IS INITIAL.
          committing = abap_true.
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X' IMPORTING return = status.
          IF status-type CA 'EAX'.
            ev_error = 'Commit reported an error. Verify the SAP transaction before retrying'.
          ENDIF.
        ENDIF.
      CATCH cx_root.
        IF committing = abap_true.
          ev_error = 'Commit status unknown'.
        ELSE.
          ev_error = 'SAP batch failed'.
        ENDIF.
    ENDTRY.
    IF ev_error IS NOT INITIAL.
      CLEAR et_replies.
      IF writing = abap_true AND committing = abap_false.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      ENDIF.
    ENDIF.
    IF writing = abap_true.
      CALL FUNCTION 'HU_PACKING_REFRESH'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
