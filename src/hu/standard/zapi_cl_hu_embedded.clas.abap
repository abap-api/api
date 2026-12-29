"! Handling units of this system: BAPI_HU_CREATE and BAPI_HU_PACK.
"! It never commits and never resets a buffer: the caller owns the LUW, commits after
"! a call that returned and rolls back after one that raised.
CLASS zapi_cl_hu_embedded DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu.
  PRIVATE SECTION.
    METHODS proposal
      IMPORTING is_item            TYPE zapi_if_hu=>ty_item
                iv_werks           TYPE zapi_if_types=>ty_werks
                iv_lgort           TYPE zapi_if_types=>ty_lgort
      RETURNING VALUE(rs_proposal) TYPE bapihuitmproposal
      RAISING   zapi_cx_error.
    METHODS number
      IMPORTING iv_exidv      TYPE zapi_if_hu=>ty_exidv
      RETURNING VALUE(result) TYPE exidv.
ENDCLASS.

CLASS zapi_cl_hu_embedded IMPLEMENTATION.
  METHOD number.
    result = iv_exidv.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = result
      IMPORTING
        output = result.
  ENDMETHOD.

  METHOD proposal.
    IF is_item-matnr IS INITIAL OR is_item-unit IS INITIAL OR is_item-quantity <= 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Material, unit and a positive quantity are required for every item'.
    ENDIF.
    rs_proposal-hu_item_type = '1'.
    rs_proposal-pack_qty = is_item-quantity.
    rs_proposal-base_unit_qty = is_item-unit.
    rs_proposal-plant = is_item-werks.
    IF rs_proposal-plant IS INITIAL.
      rs_proposal-plant = iv_werks.
    ENDIF.
    rs_proposal-stge_loc = is_item-lgort.
    IF rs_proposal-stge_loc IS INITIAL.
      rs_proposal-stge_loc = iv_lgort.
    ENDIF.
    rs_proposal-batch = is_item-charg.
    zapi_cl_bapi=>set_material( EXPORTING iv_matnr = is_item-matnr
                                CHANGING  cs_data  = rs_proposal ).
  ENDMETHOD.

  METHOD zapi_if_hu~create.
    DATA ls_header TYPE bapihuhdrproposal.
    DATA ls_proposal TYPE bapihuitmproposal.
    DATA lt_proposals TYPE STANDARD TABLE OF bapihuitmproposal WITH DEFAULT KEY.
    DATA lt_return TYPE zapi_cl_bapi=>ty_return.
    DATA lv_exidv TYPE exidv.
    DATA ls_item TYPE zapi_if_hu=>ty_item.
    IF is_request-vhilm IS INITIAL OR is_request-werks IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Packaging material and plant are required'.
    ENDIF.
    IF is_request-exidv IS NOT INITIAL.
      ls_header-hu_exid = number( is_request-exidv ).
    ENDIF.
    ls_header-plant = is_request-werks.
    ls_header-stge_loc = is_request-lgort.
    zapi_cl_bapi=>set_material( EXPORTING iv_matnr = is_request-vhilm
                                          iv_field = `PACK_MAT`
                                CHANGING  cs_data  = ls_header ).
    LOOP AT is_request-items INTO ls_item.
      ls_proposal = proposal( is_item  = ls_item
                              iv_werks = is_request-werks
                              iv_lgort = is_request-lgort ).
      APPEND ls_proposal TO lt_proposals.
    ENDLOOP.
    CALL FUNCTION 'BAPI_HU_CREATE'
      EXPORTING
        headerproposal = ls_header
      IMPORTING
        hukey          = lv_exidv
      TABLES
        itemsproposal  = lt_proposals
        return         = lt_return
      EXCEPTIONS
        error_message  = 1
        OTHERS         = 2.
    IF sy-subrc <> 0.
      zapi_cl_bapi=>raise_sy( ).
    ENDIF.
    zapi_cl_bapi=>check( lt_return ).
    IF lv_exidv IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'No handling unit was created'.
    ENDIF.
    rs_response-exidv = lv_exidv.
  ENDMETHOD.

  METHOD zapi_if_hu~pack.
    DATA ls_proposal TYPE bapihuitmproposal.
    DATA lt_return TYPE zapi_cl_bapi=>ty_return.
    DATA lv_exidv TYPE exidv.
    DATA ls_item TYPE zapi_if_hu=>ty_item.
    IF is_request-exidv IS INITIAL OR is_request-items IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Handling unit and at least one item are required'.
    ENDIF.
    lv_exidv = number( is_request-exidv ).
    LOOP AT is_request-items INTO ls_item.
      ls_proposal = proposal( is_item  = ls_item
                              iv_werks = is_request-werks
                              iv_lgort = is_request-lgort ).
      CLEAR lt_return.
      CALL FUNCTION 'BAPI_HU_PACK'
        EXPORTING
          hukey         = lv_exidv
          itemproposal  = ls_proposal
        TABLES
          return        = lt_return
        EXCEPTIONS
          error_message = 1
          OTHERS        = 2.
      IF sy-subrc <> 0.
        zapi_cl_bapi=>raise_sy( ).
      ENDIF.
      zapi_cl_bapi=>check( lt_return ).
    ENDLOOP.
    rs_response-exidv = lv_exidv.
  ENDMETHOD.
ENDCLASS.
