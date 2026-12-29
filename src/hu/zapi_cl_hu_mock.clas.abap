"! Handling units in memory. Each instance owns its data. It checks required fields,
"! positive quantities and that a handling unit exists, and stores a call completely
"! or not at all. It knows no customizing, stock or locks.
CLASS zapi_cl_hu_mock DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu.
    TYPES:
      BEGIN OF ty_header,
        exidv TYPE zapi_if_hu=>ty_exidv,
        vhilm TYPE zapi_if_types=>ty_matnr,
        werks TYPE zapi_if_types=>ty_werks,
        lgort TYPE zapi_if_types=>ty_lgort,
      END OF ty_header.
    TYPES ty_headers TYPE STANDARD TABLE OF ty_header WITH DEFAULT KEY.
    TYPES:
      BEGIN OF ty_content,
        exidv    TYPE zapi_if_hu=>ty_exidv,
        matnr    TYPE zapi_if_types=>ty_matnr,
        quantity TYPE zapi_if_types=>ty_quantity,
        unit     TYPE zapi_if_types=>ty_unit,
        werks    TYPE zapi_if_types=>ty_werks,
        lgort    TYPE zapi_if_types=>ty_lgort,
        charg    TYPE zapi_if_types=>ty_charg,
      END OF ty_content.
    TYPES ty_contents TYPE STANDARD TABLE OF ty_content WITH DEFAULT KEY.
    DATA headers TYPE ty_headers READ-ONLY.
    DATA contents TYPE ty_contents READ-ONLY.
  PRIVATE SECTION.
    DATA last_number TYPE n LENGTH 10 VALUE '1000000000'.
    METHODS stage
      IMPORTING iv_exidv           TYPE zapi_if_hu=>ty_exidv
                iv_werks           TYPE zapi_if_types=>ty_werks
                iv_lgort           TYPE zapi_if_types=>ty_lgort
                it_items           TYPE zapi_if_hu=>ty_items
      RETURNING VALUE(rt_contents) TYPE ty_contents
      RAISING   zapi_cx_error.
ENDCLASS.

CLASS zapi_cl_hu_mock IMPLEMENTATION.
  METHOD stage.
    DATA ls_item TYPE zapi_if_hu=>ty_item.
    DATA ls_content TYPE ty_content.
    DATA lv_text TYPE string.
    LOOP AT it_items INTO ls_item.
      IF ls_item-matnr IS INITIAL OR ls_item-unit IS INITIAL OR ls_item-quantity <= 0.
        lv_text = |Item { sy-tabix }: material, unit and a positive quantity are required|.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = lv_text.
      ENDIF.
      CLEAR ls_content.
      MOVE-CORRESPONDING ls_item TO ls_content.
      ls_content-exidv = iv_exidv.
      IF ls_content-werks IS INITIAL.
        ls_content-werks = iv_werks.
      ENDIF.
      IF ls_content-lgort IS INITIAL.
        ls_content-lgort = iv_lgort.
      ENDIF.
      APPEND ls_content TO rt_contents.
    ENDLOOP.
  ENDMETHOD.

  METHOD zapi_if_hu~create.
    DATA ls_header TYPE ty_header.
    DATA lt_staged TYPE ty_contents.
    DATA lv_next TYPE n LENGTH 10.
    IF is_request-vhilm IS INITIAL OR is_request-werks IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Packaging material and plant are required'.
    ENDIF.
    ls_header-exidv = is_request-exidv.
    IF ls_header-exidv IS INITIAL.
      lv_next = last_number + 1.
      ls_header-exidv = lv_next.
    ENDIF.
    READ TABLE headers WITH KEY exidv = ls_header-exidv TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The handling unit exists already'.
    ENDIF.
    lt_staged = stage( iv_exidv = ls_header-exidv
                       iv_werks = is_request-werks
                       iv_lgort = is_request-lgort
                       it_items = is_request-items ).
    IF is_request-exidv IS INITIAL.
      last_number = lv_next.
    ENDIF.
    ls_header-vhilm = is_request-vhilm.
    ls_header-werks = is_request-werks.
    ls_header-lgort = is_request-lgort.
    APPEND ls_header TO headers.
    APPEND LINES OF lt_staged TO contents.
    rs_response-exidv = ls_header-exidv.
  ENDMETHOD.

  METHOD zapi_if_hu~pack.
    DATA ls_header TYPE ty_header.
    DATA lt_staged TYPE ty_contents.
    DATA lv_werks TYPE zapi_if_types=>ty_werks.
    DATA lv_lgort TYPE zapi_if_types=>ty_lgort.
    IF is_request-exidv IS INITIAL OR is_request-items IS INITIAL.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'Handling unit and at least one item are required'.
    ENDIF.
    READ TABLE headers INTO ls_header WITH KEY exidv = is_request-exidv.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zapi_cx_error
        EXPORTING
          iv_text = 'The handling unit does not exist'.
    ENDIF.
    lv_werks = is_request-werks.
    IF lv_werks IS INITIAL.
      lv_werks = ls_header-werks.
    ENDIF.
    lv_lgort = is_request-lgort.
    IF lv_lgort IS INITIAL.
      lv_lgort = ls_header-lgort.
    ENDIF.
    lt_staged = stage( iv_exidv = is_request-exidv
                       iv_werks = lv_werks
                       iv_lgort = lv_lgort
                       it_items = is_request-items ).
    APPEND LINES OF lt_staged TO contents.
    rs_response-exidv = is_request-exidv.
  ENDMETHOD.
ENDCLASS.
