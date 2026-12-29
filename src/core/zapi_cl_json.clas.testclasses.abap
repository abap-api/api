CLASS ltcl_json DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_item,
        matnr    TYPE c LENGTH 10,
        quantity TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_item.
    TYPES:
      BEGIN OF ty_document,
        name  TYPE string,
        plant TYPE c LENGTH 4,
        count TYPE i,
        year  TYPE n LENGTH 4,
        flag  TYPE c LENGTH 1,
        items TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY,
      END OF ty_document.
    METHODS parse
      IMPORTING iv_json            TYPE string
      RETURNING VALUE(rs_document) TYPE ty_document
      RAISING   zapi_cx_error.
    METHODS rejects
      IMPORTING iv_json TYPE string.
    METHODS round_trip FOR TESTING RAISING zapi_cx_error.
    METHODS written_form FOR TESTING RAISING zapi_cx_error.
    METHODS tolerant FOR TESTING RAISING zapi_cx_error.
    METHODS escapes FOR TESTING RAISING zapi_cx_error.
    METHODS member FOR TESTING RAISING zapi_cx_error.
    METHODS invalid FOR TESTING.
ENDCLASS.

CLASS ltcl_json IMPLEMENTATION.
  METHOD parse.
    zapi_cl_json=>parse( EXPORTING iv_json = iv_json
                         CHANGING  cs_data = rs_document ).
  ENDMETHOD.

  METHOD rejects.
    DATA ls_document TYPE ty_document.
    TRY.
        ls_document = parse( iv_json ).
        cl_abap_unit_assert=>fail( iv_json ).
      CATCH zapi_cx_error.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD round_trip.
    DATA ls_document TYPE ty_document.
    DATA ls_item TYPE ty_item.
    DATA ls_read TYPE ty_document.
    ls_document-name = |A "B" \\ C{ cl_abap_char_utilities=>newline } end |.
    ls_document-plant = '1000'.
    ls_document-count = -7.
    ls_document-year = '0042'.
    ls_document-flag = 'X'.
    ls_item-matnr = '4711'.
    ls_item-quantity = '-1.125'.
    APPEND ls_item TO ls_document-items.
    ls_item-matnr = '4712'.
    ls_item-quantity = 10.
    APPEND ls_item TO ls_document-items.
    ls_read = parse( zapi_cl_json=>stringify( ls_document ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_read
                                        exp = ls_document ).
  ENDMETHOD.

  METHOD written_form.
    DATA ls_document TYPE ty_document.
    DATA ls_item TYPE ty_item.
    ls_document-name = `a`.
    ls_document-count = -7.
    ls_item-matnr = '4711'.
    ls_item-quantity = '-1.5'.
    APPEND ls_item TO ls_document-items.
    cl_abap_unit_assert=>assert_equals(
      act = zapi_cl_json=>stringify( ls_document )
      exp = `{"name":"a","plant":"","count":-7,"year":"0000","flag":"",` &&
            `"items":[{"matnr":"4711","quantity":"-1.500"}]}` ).
  ENDMETHOD.

  METHOD tolerant.
    DATA ls_document TYPE ty_document.
    DATA ls_item TYPE ty_item.
    ls_document = parse(
      ` { "items" : [ {"quantity": 2.5, "matnr": "4711", "more": [1, {"a": null}]} , {} ],` &&
      ` "unknown": {"deep": ["x", true]}, "COUNT": "12", "flag": true, "year": "7", "plant": null } ` ).
    cl_abap_unit_assert=>assert_equals( act = ls_document-count
                                        exp = 12 ).
    cl_abap_unit_assert=>assert_equals( act = ls_document-flag
                                        exp = 'X' ).
    cl_abap_unit_assert=>assert_equals( act = ls_document-year
                                        exp = '0007' ).
    cl_abap_unit_assert=>assert_initial( ls_document-plant ).
    cl_abap_unit_assert=>assert_initial( ls_document-name ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_document-items )
                                        exp = 2 ).
    READ TABLE ls_document-items INTO ls_item INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_item-matnr
                                        exp = '4711' ).
    cl_abap_unit_assert=>assert_equals( act = ls_item-quantity
                                        exp = '2.5' ).
  ENDMETHOD.

  METHOD escapes.
    DATA ls_document TYPE ty_document.
    DATA lv_expected TYPE string.
    ls_document = parse( `{"name":"a\u0020b\u00e4\/\"\\\t\n"}` ).
    lv_expected = |a b{ zapi_cl_unicode=>from_utf16( `00E4` ) }/"\\{ cl_abap_char_utilities=>horizontal_tab }|.
    CONCATENATE lv_expected cl_abap_char_utilities=>newline INTO lv_expected.
    cl_abap_unit_assert=>assert_equals( act = ls_document-name
                                        exp = lv_expected ).
    cl_abap_unit_assert=>assert_equals( act = strlen( ls_document-name )
                                        exp = 9 ).
  ENDMETHOD.

  METHOD member.
    cl_abap_unit_assert=>assert_equals(
      act = zapi_cl_json=>member( iv_json = `{"a":1, "data" : {"x":[1,"}"]} ,"b":"data"}`
                                  iv_name = `data` )
      exp = `{"x":[1,"}"]}` ).
    cl_abap_unit_assert=>assert_initial(
      zapi_cl_json=>member( iv_json = `{"a":1}`
                            iv_name = `data` ) ).
  ENDMETHOD.

  METHOD invalid.
    DATA lv_deep TYPE string.
    rejects( `{"name":"a"} x` ).
    rejects( `{"name":"a"` ).
    rejects( `{"name":"a}` ).
    rejects( `{"name" "a"}` ).
    rejects( `{"name":"a",}` ).
    rejects( `{"plant":"10000"}` ).
    rejects( `{"year":"12a"}` ).
    rejects( `{"count":1.5}` ).
    rejects( `{"count":"99999999999"}` ).
    rejects( `{"items":[{"quantity":"1.1234"}]}` ).
    rejects( `{"items":{"quantity":"1"}}` ).
    rejects( `{"name":"\x"}` ).
    rejects( `{"name":"\u12G4"}` ).
    DO 40 TIMES.
      lv_deep = |[{ lv_deep }]|.
    ENDDO.
    rejects( |\{"unknown":{ lv_deep }\}| ).
  ENDMETHOD.
ENDCLASS.
