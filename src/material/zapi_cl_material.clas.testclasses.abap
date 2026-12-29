CLASS ltcl_material DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS read
      IMPORTING io_api TYPE REF TO zapi_if_material
      RAISING   cx_static_check.
    METHODS mock FOR TESTING RAISING cx_static_check.
    METHODS loopback FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltcl_material IMPLEMENTATION.
  METHOD read.
    DATA ls_request TYPE zapi_if_material=>ty_read_request.
    DATA ls_material TYPE zapi_if_material=>ty_read_response.
    DATA ls_stock TYPE zapi_if_material=>ty_stock.
    DATA lx_error TYPE REF TO zapi_cx_error.
    ls_request-matnr = '4711'.
    ls_material = io_api->read( ls_request ).
    cl_abap_unit_assert=>assert_equals( act = ls_material-description
                                        exp = 'Hex bolt M8' ).
    cl_abap_unit_assert=>assert_equals( act = ls_material-unit
                                        exp = 'ST' ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_material-stocks )
                                        exp = 2 ).
    ls_request-werks = '2000'.
    ls_material = io_api->read( ls_request ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_material-stocks )
                                        exp = 1 ).
    READ TABLE ls_material-stocks INTO ls_stock INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_stock-quantity
                                        exp = 48 ).
    ls_request-matnr = '0815'.
    TRY.
        io_api->read( ls_request ).
        cl_abap_unit_assert=>fail( 'An unknown material was found' ).
      CATCH zapi_cx_error INTO lx_error.
        cl_abap_unit_assert=>assert_equals( act = lx_error->get_text( )
                                            exp = 'Material not found' ).
    ENDTRY.
  ENDMETHOD.

  METHOD mock.
    read( zapi_cl_material=>mock( ) ).
  ENDMETHOD.

  METHOD loopback.
    read( zapi_cl_material=>loopback( ) ).
  ENDMETHOD.
ENDCLASS.
