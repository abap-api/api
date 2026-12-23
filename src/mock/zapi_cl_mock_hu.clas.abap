CLASS zapi_cl_mock_hu DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zapi_if_hu_executor.
    TYPES:
      BEGIN OF ty_hu,
        exidv TYPE zapi_if_types=>ty_exidv,
        vhilm TYPE zapi_if_types=>ty_matnr,
        werks TYPE zapi_if_types=>ty_werks,
      END OF ty_hu,
      ty_headers TYPE SORTED TABLE OF ty_hu WITH UNIQUE KEY exidv.
    DATA headers TYPE ty_headers READ-ONLY.
    DATA items TYPE zapi_if_hu_executor=>ty_operations READ-ONLY.
ENDCLASS.

CLASS zapi_cl_mock_hu IMPLEMENTATION.
  METHOD zapi_if_hu_executor~execute.
    DATA staged TYPE ty_headers.
    DATA packed TYPE zapi_if_hu_executor=>ty_operations.
    DATA op TYPE zapi_if_hu_executor=>ty_operation.
    DATA hu TYPE ty_hu.
    DATA sequence TYPE n LENGTH 10.
    DATA slots TYPE zapi_if_hu_executor=>ty_numbers.
    DATA number TYPE zapi_if_types=>ty_exidv.
    CLEAR: et_numbers, ev_error.
    staged = headers.
    packed = items.
    LOOP AT it_operations INTO op.
      CLEAR number.
      CASE op-kind.
        WHEN zapi_if_hu_executor=>create_hu.
          IF op-vhilm IS INITIAL OR op-werks IS INITIAL.
            ev_error = 'Packaging material and plant are required'.
            RETURN.
          ENDIF.
          sequence = lines( staged ) + 1.
          CONCATENATE 'HU' sequence INTO number.
          hu-exidv = number.
          hu-vhilm = op-vhilm.
          hu-werks = op-werks.
          INSERT hu INTO TABLE staged.
        WHEN zapi_if_hu_executor=>pack.
          IF op-source_index <> 0.
            IF op-source_index < 1 OR op-exidv IS NOT INITIAL.
              ev_error = 'Invalid source operation'.
              RETURN.
            ENDIF.
            READ TABLE slots INDEX op-source_index INTO op-exidv.
            IF sy-subrc <> 0 OR op-exidv IS INITIAL.
              ev_error = 'Source must be an earlier HU creation'.
              RETURN.
            ENDIF.
            CLEAR op-source_index.
          ENDIF.
          READ TABLE staged WITH TABLE KEY exidv = op-exidv TRANSPORTING NO FIELDS.
          IF sy-subrc <> 0.
            ev_error = 'Handling unit not found'.
            RETURN.
          ENDIF.
          IF op-matnr IS INITIAL OR op-quantity <= 0 OR op-unit IS INITIAL.
            ev_error = 'Material, positive quantity and unit are required'.
            RETURN.
          ENDIF.
          APPEND op TO packed.
        WHEN OTHERS.
          ev_error = 'Unknown HU operation'.
          RETURN.
      ENDCASE.
      APPEND number TO slots.
    ENDLOOP.
    headers = staged.
    items = packed.
    et_numbers = slots.
  ENDMETHOD.
ENDCLASS.
