CLASS zapi_cl_mock_sd_hu DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_hu,
        exidv TYPE zapi_if_types=>ty_exidv,
        vhilm TYPE zapi_if_types=>ty_matnr,
        werks TYPE zapi_if_types=>ty_werks,
      END OF ty_hu,
      ty_headers TYPE SORTED TABLE OF ty_hu WITH UNIQUE KEY exidv,
      ty_items TYPE STANDARD TABLE OF zapi_if_batch=>ty_sd_hu_pack_material WITH DEFAULT KEY.
    DATA headers TYPE ty_headers READ-ONLY.
    DATA items TYPE ty_items READ-ONLY.
    METHODS begin.
    METHODS finish IMPORTING publish TYPE abap_bool.
    METHODS create CHANGING op TYPE zapi_if_batch=>ty_sd_hu_create error TYPE string.
    METHODS pack_material CHANGING op TYPE zapi_if_batch=>ty_sd_hu_pack_material error TYPE string.
  PRIVATE SECTION.
    DATA staged TYPE ty_headers.
    DATA packed TYPE ty_items.
ENDCLASS.

CLASS zapi_cl_mock_sd_hu IMPLEMENTATION.
  METHOD begin.
    staged = headers.
    packed = items.
  ENDMETHOD.

  METHOD create.
    DATA hu TYPE ty_hu.
    DATA sequence TYPE n LENGTH 10.
    IF op-iv_vhilm IS INITIAL OR op-iv_werks IS INITIAL.
      error = 'Packaging material and plant are required'.
      RETURN.
    ENDIF.
    sequence = lines( staged ) + 1.
    CONCATENATE 'HU' sequence INTO hu-exidv.
    hu-vhilm = op-iv_vhilm.
    hu-werks = op-iv_werks.
    INSERT hu INTO TABLE staged.
    op-out_exidv = hu-exidv.
  ENDMETHOD.

  METHOD pack_material.
    DATA header TYPE ty_hu.
    READ TABLE staged WITH TABLE KEY exidv = op-iv_exidv INTO header.
    IF sy-subrc <> 0.
      error = 'Handling unit not found'.
    ELSEIF op-has_werks = abap_true AND op-iv_werks <> header-werks.
      error = 'Plant does not match HU creation'.
    ELSEIF op-iv_matnr IS INITIAL OR op-iv_quantity <= 0 OR op-iv_unit IS INITIAL.
      error = 'Material, positive quantity and unit are required'.
    ELSE.
      APPEND op TO packed.
    ENDIF.
  ENDMETHOD.

  METHOD finish.
    IF publish = abap_true.
      headers = staged.
      items = packed.
    ENDIF.
    CLEAR: staged, packed.
  ENDMETHOD.
ENDCLASS.
