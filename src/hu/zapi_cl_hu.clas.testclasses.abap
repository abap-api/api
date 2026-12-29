CLASS ltcl_hu DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mock TYPE REF TO zapi_cl_hu_mock.
    DATA transport TYPE REF TO zapi_cl_loopback.
    DATA local TYPE REF TO zapi_if_hu.
    DATA remote TYPE REF TO zapi_if_hu.
    METHODS setup.
    METHODS request
      IMPORTING iv_quantity       TYPE zapi_if_types=>ty_quantity DEFAULT 10
      RETURNING VALUE(rs_request) TYPE zapi_if_hu=>ty_create_request.
    METHODS create_with_items FOR TESTING RAISING cx_static_check.
    METHODS all_or_nothing FOR TESTING RAISING cx_static_check.
    METHODS pack_existing FOR TESTING RAISING cx_static_check.
    METHODS remote_create FOR TESTING RAISING cx_static_check.
    METHODS remote_error FOR TESTING RAISING cx_static_check.
    METHODS lost_answer_is_repeatable FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltcl_hu IMPLEMENTATION.
  METHOD setup.
    DATA lo_handler TYPE REF TO zapi_cl_hu_handler.
    CREATE OBJECT mock.
    local = mock.
    CREATE OBJECT transport.
    CREATE OBJECT lo_handler
      EXPORTING
        io_backend = mock.
    transport->dispatch->register( iv_object  = `hu`
                                   io_handler = lo_handler ).
    remote = zapi_cl_hu=>remote( transport ).
  ENDMETHOD.

  METHOD request.
    DATA ls_item TYPE zapi_if_hu=>ty_item.
    rs_request-vhilm = 'PAL'.
    rs_request-werks = '1000'.
    ls_item-matnr = '4711'.
    ls_item-quantity = 10.
    ls_item-unit = 'ST'.
    APPEND ls_item TO rs_request-items.
    ls_item-matnr = 'A "B" \ C'.
    ls_item-quantity = iv_quantity.
    ls_item-werks = '2000'.
    APPEND ls_item TO rs_request-items.
  ENDMETHOD.

  METHOD create_with_items.
    DATA ls_created TYPE zapi_if_hu=>ty_create_response.
    DATA ls_content TYPE zapi_cl_hu_mock=>ty_content.
    ls_created = local->create( request( ) ).
    cl_abap_unit_assert=>assert_not_initial( ls_created-exidv ).
    cl_abap_unit_assert=>assert_equals( act = lines( mock->headers )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lines( mock->contents )
                                        exp = 2 ).
    READ TABLE mock->contents INTO ls_content INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_content-exidv
                                        exp = ls_created-exidv ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-werks
                                        exp = '1000' ).
    READ TABLE mock->contents INTO ls_content INDEX 2.
    cl_abap_unit_assert=>assert_equals( act = ls_content-werks
                                        exp = '2000' ).
  ENDMETHOD.

  METHOD all_or_nothing.
    DATA lx_error TYPE REF TO zapi_cx_error.
    TRY.
        local->create( request( 0 ) ).
        cl_abap_unit_assert=>fail( 'A zero quantity was accepted' ).
      CATCH zapi_cx_error INTO lx_error.
        cl_abap_unit_assert=>assert_char_cp( act = lx_error->get_text( )
                                             exp = 'Item 2*' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( mock->headers ).
    cl_abap_unit_assert=>assert_initial( mock->contents ).
  ENDMETHOD.

  METHOD pack_existing.
    DATA ls_created TYPE zapi_if_hu=>ty_create_response.
    DATA ls_create TYPE zapi_if_hu=>ty_create_request.
    DATA ls_pack TYPE zapi_if_hu=>ty_pack_request.
    ls_create = request( ).
    CLEAR ls_create-items.
    ls_created = local->create( ls_create ).
    ls_create = request( ).
    ls_pack-exidv = ls_created-exidv.
    ls_pack-items = ls_create-items.
    local->pack( ls_pack ).
    cl_abap_unit_assert=>assert_equals( act = lines( mock->contents )
                                        exp = 2 ).
    ls_pack-exidv = '999'.
    TRY.
        local->pack( ls_pack ).
        cl_abap_unit_assert=>fail( 'An unknown handling unit was accepted' ).
      CATCH zapi_cx_error.
        cl_abap_unit_assert=>assert_equals( act = lines( mock->contents )
                                            exp = 2 ).
    ENDTRY.
  ENDMETHOD.

  METHOD remote_create.
    DATA ls_created TYPE zapi_if_hu=>ty_create_response.
    DATA ls_content TYPE zapi_cl_hu_mock=>ty_content.
    ls_created = remote->create( request( '1.125' ) ).
    cl_abap_unit_assert=>assert_not_initial( ls_created-exidv ).
    cl_abap_unit_assert=>assert_equals( act = transport->requests
                                        exp = 1 ).
    READ TABLE mock->contents INTO ls_content INDEX 2.
    cl_abap_unit_assert=>assert_equals( act = ls_content-matnr
                                        exp = 'A "B" \ C' ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-quantity
                                        exp = '1.125' ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-exidv
                                        exp = ls_created-exidv ).
  ENDMETHOD.

  METHOD remote_error.
    DATA lx_error TYPE REF TO zapi_cx_error.
    TRY.
        remote->create( request( 0 ) ).
        cl_abap_unit_assert=>fail( 'A zero quantity was accepted' ).
      CATCH zapi_cx_error INTO lx_error.
        cl_abap_unit_assert=>assert_char_cp( act = lx_error->get_text( )
                                             exp = 'Item 2*' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( mock->headers ).
    cl_abap_unit_assert=>assert_equals( act = transport->luw->rollbacks
                                        exp = 1 ).
  ENDMETHOD.

  METHOD lost_answer_is_repeatable.
    DATA lx_unknown TYPE REF TO zapi_cx_unknown.
    DATA ls_created TYPE zapi_if_hu=>ty_create_response.
    DATA ls_header TYPE zapi_cl_hu_mock=>ty_header.
    transport->lose_next_answer( ).
    TRY.
        remote->create( request( ) ).
        cl_abap_unit_assert=>fail( 'The lost answer went unnoticed' ).
      CATCH zapi_cx_unknown INTO lx_unknown.
        cl_abap_unit_assert=>assert_not_initial( lx_unknown->request_id ).
    ENDTRY.
    ls_created = remote->create( is_request    = request( )
                                 iv_request_id = lx_unknown->request_id ).
    cl_abap_unit_assert=>assert_equals( act = lines( mock->headers )
                                        exp = 1 ).
    READ TABLE mock->headers INTO ls_header INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_created-exidv
                                        exp = ls_header-exidv ).
    cl_abap_unit_assert=>assert_equals( act = transport->requests
                                        exp = 2 ).
  ENDMETHOD.
ENDCLASS.
