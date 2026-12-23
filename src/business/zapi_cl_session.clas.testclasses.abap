CLASS ltcl_hu DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mock TYPE REF TO zapi_cl_mock_hu.
    DATA api TYPE REF TO zapi_if_business.
    DATA hu TYPE REF TO zapi_if_sd_hu.
    DATA created TYPE REF TO zapi_cl_hu_create_result.
    DATA packed TYPE REF TO zapi_cl_result.
    DATA outcome TYPE REF TO zapi_cl_result.
    METHODS setup.
    METHODS direct FOR TESTING.
    METHODS remote FOR TESTING.
    METHODS two_sources FOR TESTING.
    METHODS failed_pack FOR TESTING.
    METHODS both_or_neither FOR TESTING.
    METHODS foreign_and_stale FOR TESTING.
    METHODS cancelled FOR TESTING.
ENDCLASS.

CLASS ltcl_hu IMPLEMENTATION.
  METHOD setup.
    CREATE OBJECT mock.
    CREATE OBJECT api TYPE zapi_cl_session EXPORTING io_executor = mock.
    hu = api->sd_hu( ).
  ENDMETHOD.

  METHOD remote.
    DATA transport TYPE REF TO zapi_cl_hu_loopback.
    DATA item TYPE zapi_if_hu_executor=>ty_operation.
    CREATE OBJECT transport.
    api = zapi_cl_business=>remote( transport ).
    api->begin( ).
    created = api->sd_hu( )->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    packed = api->sd_hu( )->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4711' iv_quantity = 10 iv_unit = 'ST' ).
    ASSERT transport->requests = 0.
    outcome = api->commit( ).
    ASSERT transport->requests = 1.
    ASSERT outcome->is_error = abap_false.
    ASSERT packed->pending = abap_false.
    ASSERT created->exidv IS NOT INITIAL.
    READ TABLE transport->backend->items INDEX 1 INTO item.
    ASSERT item-exidv = created->exidv.
    ASSERT item-quantity = 10.
  ENDMETHOD.

  METHOD direct.
    api = zapi_cl_business=>mock( ).
    created = api->sd_hu( )->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    ASSERT created->pending = abap_false.
    ASSERT created->exidv IS NOT INITIAL.
    packed = api->sd_hu( )->pack_material(
      iv_exidv = created->exidv iv_matnr = '4711' iv_quantity = 10 iv_unit = 'ST' ).
    ASSERT packed->is_error = abap_false.
    ASSERT packed->pending = abap_false.
  ENDMETHOD.

  METHOD two_sources.
    DATA second TYPE REF TO zapi_cl_hu_create_result.
    DATA item TYPE zapi_if_hu_executor=>ty_operation.
    api->begin( ).
    created = hu->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    second = hu->create( iv_vhilm = 'BOX' iv_werks = '1000' ).
    packed = hu->pack_material(
      io_exidv = second->ref_exidv( ) iv_matnr = '4711' iv_quantity = 10 iv_unit = 'ST' ).
    hu->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4712' iv_quantity = 1 iv_unit = 'ST' ).
    ASSERT created->pending = abap_true.
    ASSERT packed->pending = abap_true.
    ASSERT created->exidv IS INITIAL.
    ASSERT mock->headers IS INITIAL.
    outcome = api->commit( ).
    ASSERT outcome->is_error = abap_false.
    ASSERT packed->pending = abap_false.
    ASSERT created->exidv <> second->exidv.
    ASSERT lines( mock->items ) = 2.
    READ TABLE mock->items INDEX 1 INTO item.
    ASSERT item-exidv = second->exidv.
    ASSERT item-quantity = 10.
    READ TABLE mock->items INDEX 2 INTO item.
    ASSERT item-exidv = created->exidv.
  ENDMETHOD.

  METHOD failed_pack.
    api->begin( ).
    created = hu->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    hu->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4711' iv_quantity = 1 iv_unit = 'ST' ).
    packed = hu->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4712' iv_quantity = 0 iv_unit = 'ST' ).
    outcome = api->commit( ).
    ASSERT outcome->is_error = abap_true.
    ASSERT packed->is_error = abap_true.
    ASSERT created->is_error = abap_true.
    ASSERT created->exidv IS INITIAL.
    ASSERT mock->headers IS INITIAL.
    ASSERT mock->items IS INITIAL.
  ENDMETHOD.

  METHOD both_or_neither.
    api->begin( ).
    created = hu->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    packed = hu->pack_material( iv_exidv = 'ABC' io_exidv = created->ref_exidv( )
      iv_matnr = '4711' iv_quantity = 1 iv_unit = 'ST' ).
    ASSERT packed->is_error = abap_true.
    outcome = api->commit( ).
    ASSERT outcome->is_error = abap_true.
    ASSERT mock->headers IS INITIAL.
    packed = hu->pack_material( iv_matnr = '4711' iv_quantity = 1 iv_unit = 'ST' ).
    ASSERT packed->is_error = abap_true.
  ENDMETHOD.

  METHOD foreign_and_stale.
    DATA other TYPE REF TO zapi_if_business.
    other = zapi_cl_business=>mock( ).
    other->begin( ).
    created = other->sd_hu( )->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    api->begin( ).
    hu->create( iv_vhilm = 'BOX' iv_werks = '1000' ).
    hu->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4711' iv_quantity = 1 iv_unit = 'ST' ).
    outcome = api->commit( ).
    ASSERT outcome->is_error = abap_true.
    ASSERT mock->headers IS INITIAL.
    other->commit( ).
    other->begin( ).
    other->sd_hu( )->pack_material(
      io_exidv = created->ref_exidv( ) iv_matnr = '4711' iv_quantity = 1 iv_unit = 'ST' ).
    outcome = other->commit( ).
    ASSERT outcome->is_error = abap_true.
  ENDMETHOD.

  METHOD cancelled.
    api->begin( ).
    created = hu->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    api->rollback( ).
    ASSERT created->pending = abap_false.
    ASSERT created->is_error = abap_true.
    ASSERT mock->headers IS INITIAL.
    created = hu->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
    ASSERT created->exidv IS NOT INITIAL.
  ENDMETHOD.
ENDCLASS.
