"! JSON by field name. Structures become objects, standard tables arrays, and back.
"! Member names are the component names in lower case. Reading is tolerant: member
"! order is free, unknown members are skipped, missing ones stay initial.
"! Supported fields: c, n, string, i and p. An i is written as a JSON number, a p as a
"! string with a decimal point, so no client loses digits; both are read from either.
CLASS zapi_cl_json DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS c_max_length TYPE i VALUE 1048576.
    CONSTANTS c_max_depth TYPE i VALUE 32.
    "! Serializes a structure, a standard table or a field.
    CLASS-METHODS stringify
      IMPORTING is_data       TYPE any
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error.
    "! Reads a JSON text into a structure, a standard table or a field.
    CLASS-METHODS parse
      IMPORTING iv_json TYPE string
      CHANGING  cs_data TYPE any
      RAISING   zapi_cx_error.
    "! The JSON text of one member of the root object, empty if it has none.
    CLASS-METHODS member
      IMPORTING iv_json       TYPE string
                iv_name       TYPE string
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error.
    "! A text as a JSON string, with quotes.
    CLASS-METHODS quote
      IMPORTING iv_text       TYPE clike
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    DATA json TYPE string.
    DATA size TYPE i.
    DATA pos TYPE i.
    DATA depth TYPE i.
    METHODS constructor
      IMPORTING iv_json TYPE string
      RAISING   zapi_cx_error.
    METHODS fail
      IMPORTING iv_text TYPE string
      RAISING   zapi_cx_error.
    "! The next character behind white space, without consuming it. Empty at the end.
    METHODS peek
      RETURNING VALUE(result) TYPE string.
    METHODS expect
      IMPORTING iv_char TYPE string
      RAISING   zapi_cx_error.
    "! Consumes a separator: true if another element follows, false at iv_close.
    METHODS more
      IMPORTING iv_close      TYPE string
      RETURNING VALUE(result) TYPE abap_bool
      RAISING   zapi_cx_error.
    METHODS enter
      IMPORTING iv_open TYPE string
      RAISING   zapi_cx_error.
    METHODS read_string
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error.
    "! The hex digits of a run of \uXXXX escapes
    METHODS read_unicode
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error.
    "! A number, true, false or null as written
    METHODS read_literal
      RETURNING VALUE(result) TYPE string
      RAISING   zapi_cx_error.
    METHODS skip_value
      RAISING zapi_cx_error.
    METHODS read_value
      CHANGING cs_data TYPE any
      RAISING  zapi_cx_error.
    METHODS read_object
      IMPORTING io_type TYPE REF TO cl_abap_typedescr
      CHANGING  cs_data TYPE any
      RAISING   zapi_cx_error.
    METHODS read_array
      IMPORTING io_type TYPE REF TO cl_abap_typedescr
      CHANGING  cs_data TYPE any
      RAISING   zapi_cx_error.
    METHODS read_field
      IMPORTING io_type TYPE REF TO cl_abap_typedescr
      CHANGING  cv_data TYPE any
      RAISING   zapi_cx_error.
    CLASS-METHODS is_decimal
      IMPORTING iv_text       TYPE string
                iv_decimals   TYPE i
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS write
      IMPORTING is_data TYPE any
      CHANGING  cv_json TYPE string
      RAISING   zapi_cx_error.
    CLASS-METHODS number_text
      IMPORTING iv_number     TYPE any
      RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zapi_cl_json IMPLEMENTATION.
  METHOD constructor.
    json = iv_json.
    size = strlen( json ).
    IF size > c_max_length.
      fail( `Message too long` ).
    ENDIF.
  ENDMETHOD.

  METHOD fail.
    DATA lv_text TYPE string.
    lv_text = |Invalid JSON at { pos }: { iv_text }|.
    RAISE EXCEPTION TYPE zapi_cx_error
      EXPORTING
        iv_text = lv_text.
  ENDMETHOD.

  METHOD parse.
    DATA lo_json TYPE REF TO zapi_cl_json.
    CREATE OBJECT lo_json
      EXPORTING
        iv_json = iv_json.
    lo_json->read_value( CHANGING cs_data = cs_data ).
    IF lo_json->peek( ) IS NOT INITIAL.
      lo_json->fail( `Text behind the value` ).
    ENDIF.
  ENDMETHOD.

  METHOD member.
    DATA lo_json TYPE REF TO zapi_cl_json.
    DATA lv_name TYPE string.
    DATA lv_wanted TYPE string.
    DATA lv_start TYPE i.
    DATA lv_length TYPE i.
    CREATE OBJECT lo_json
      EXPORTING
        iv_json = iv_json.
    lv_wanted = to_upper( iv_name ).
    lo_json->enter( `{` ).
    IF lo_json->peek( ) = `}`.
      lo_json->pos = lo_json->pos + 1.
    ELSE.
      DO.
        lv_name = to_upper( lo_json->read_string( ) ).
        lo_json->expect( `:` ).
        lo_json->peek( ).
        lv_start = lo_json->pos.
        lo_json->skip_value( ).
        IF lv_name = lv_wanted.
          lv_length = lo_json->pos - lv_start.
          result = iv_json+lv_start(lv_length).
        ENDIF.
        IF lo_json->more( `}` ) = abap_false.
          EXIT.
        ENDIF.
      ENDDO.
    ENDIF.
    IF lo_json->peek( ) IS NOT INITIAL.
      lo_json->fail( `Text behind the value` ).
    ENDIF.
  ENDMETHOD.

  METHOD peek.
    DATA lv_char TYPE string.
    DATA lv_cr TYPE c LENGTH 1.
    lv_cr = cl_abap_char_utilities=>cr_lf.
    WHILE pos < size.
      lv_char = json+pos(1).
      IF lv_char <> ` ` AND lv_char <> cl_abap_char_utilities=>horizontal_tab
          AND lv_char <> cl_abap_char_utilities=>newline AND lv_char <> lv_cr.
        result = lv_char.
        RETURN.
      ENDIF.
      pos = pos + 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD expect.
    IF peek( ) <> iv_char.
      fail( |{ iv_char } expected| ).
    ENDIF.
    pos = pos + 1.
  ENDMETHOD.

  METHOD more.
    DATA lv_char TYPE string.
    lv_char = peek( ).
    IF lv_char = `,`.
      pos = pos + 1.
      result = abap_true.
    ELSEIF lv_char = iv_close.
      pos = pos + 1.
      depth = depth - 1.
    ELSE.
      fail( |, or { iv_close } expected| ).
    ENDIF.
  ENDMETHOD.

  METHOD enter.
    expect( iv_open ).
    depth = depth + 1.
    IF depth > c_max_depth.
      fail( `Nested too deeply` ).
    ENDIF.
  ENDMETHOD.

  METHOD read_string.
    DATA lv_char TYPE string.
    DATA lv_cr TYPE c LENGTH 1.
    lv_cr = cl_abap_char_utilities=>cr_lf.
    expect( `"` ).
    WHILE pos < size.
      lv_char = json+pos(1).
      pos = pos + 1.
      IF lv_char = `"`.
        RETURN.
      ENDIF.
      IF lv_char <> `\`.
        CONCATENATE result lv_char INTO result RESPECTING BLANKS.
        CONTINUE.
      ENDIF.
      IF pos >= size.
        EXIT.
      ENDIF.
      lv_char = json+pos(1).
      pos = pos + 1.
      CASE lv_char.
        WHEN `"` OR `\` OR `/`.
          CONCATENATE result lv_char INTO result RESPECTING BLANKS.
        WHEN `b`.
          CONCATENATE result cl_abap_char_utilities=>backspace INTO result RESPECTING BLANKS.
        WHEN `f`.
          CONCATENATE result cl_abap_char_utilities=>form_feed INTO result RESPECTING BLANKS.
        WHEN `n`.
          CONCATENATE result cl_abap_char_utilities=>newline INTO result RESPECTING BLANKS.
        WHEN `r`.
          CONCATENATE result lv_cr INTO result RESPECTING BLANKS.
        WHEN `t`.
          CONCATENATE result cl_abap_char_utilities=>horizontal_tab INTO result RESPECTING BLANKS.
        WHEN `u`.
          pos = pos - 2.
          lv_char = zapi_cl_unicode=>from_utf16( read_unicode( ) ).
          CONCATENATE result lv_char INTO result RESPECTING BLANKS.
        WHEN OTHERS.
          fail( `Unknown escape` ).
      ENDCASE.
    ENDWHILE.
    fail( `String not closed` ).
  ENDMETHOD.

  METHOD read_unicode.
    DATA lv_hex TYPE string.
    DATA lv_off TYPE i.
    WHILE pos + 6 <= size.
      IF json+pos(2) <> `\u`.
        EXIT.
      ENDIF.
      lv_off = pos + 2.
      lv_hex = to_upper( json+lv_off(4) ).
      IF lv_hex CN '0123456789ABCDEF'.
        fail( `Invalid \u escape` ).
      ENDIF.
      CONCATENATE result lv_hex INTO result.
      pos = pos + 6.
    ENDWHILE.
    IF result IS INITIAL.
      fail( `Invalid \u escape` ).
    ENDIF.
  ENDMETHOD.

  METHOD read_literal.
    DATA lv_char TYPE string.
    peek( ).
    WHILE pos < size.
      lv_char = json+pos(1).
      IF lv_char CN '0123456789+-.eEtrufalsn'.
        EXIT.
      ENDIF.
      CONCATENATE result lv_char INTO result.
      pos = pos + 1.
    ENDWHILE.
    IF result = `true` OR result = `false` OR result = `null`.
      RETURN.
    ENDIF.
    IF result IS INITIAL OR result CN '0123456789+-.eE'.
      fail( `Value expected` ).
    ENDIF.
  ENDMETHOD.

  METHOD skip_value.
    CASE peek( ).
      WHEN `{`.
        enter( `{` ).
        IF peek( ) = `}`.
          more( `}` ).
          RETURN.
        ENDIF.
        DO.
          read_string( ).
          expect( `:` ).
          skip_value( ).
          IF more( `}` ) = abap_false.
            EXIT.
          ENDIF.
        ENDDO.
      WHEN `[`.
        enter( `[` ).
        IF peek( ) = `]`.
          more( `]` ).
          RETURN.
        ENDIF.
        DO.
          skip_value( ).
          IF more( `]` ) = abap_false.
            EXIT.
          ENDIF.
        ENDDO.
      WHEN `"`.
        read_string( ).
      WHEN OTHERS.
        read_literal( ).
    ENDCASE.
  ENDMETHOD.

  METHOD read_value.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    lo_type = cl_abap_typedescr=>describe_by_data( cs_data ).
    CASE lo_type->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        read_object( EXPORTING io_type = lo_type
                     CHANGING  cs_data = cs_data ).
      WHEN cl_abap_typedescr=>kind_table.
        read_array( EXPORTING io_type = lo_type
                    CHANGING  cs_data = cs_data ).
      WHEN cl_abap_typedescr=>kind_elem.
        read_field( EXPORTING io_type = lo_type
                    CHANGING  cv_data = cs_data ).
      WHEN OTHERS.
        fail( `Unsupported ABAP type` ).
    ENDCASE.
  ENDMETHOD.

  METHOD read_object.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lv_name TYPE string.
    FIELD-SYMBOLS <lv_field> TYPE any.
    CLEAR cs_data.
    IF peek( ) = `n`.
      IF read_literal( ) <> `null`.
        fail( `Object expected` ).
      ENDIF.
      RETURN.
    ENDIF.
    lo_struct ?= io_type.
    enter( `{` ).
    IF peek( ) = `}`.
      more( `}` ).
      RETURN.
    ENDIF.
    DO.
      lv_name = to_upper( read_string( ) ).
      expect( `:` ).
      UNASSIGN <lv_field>.
      READ TABLE lo_struct->components WITH KEY name = lv_name TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        ASSIGN COMPONENT lv_name OF STRUCTURE cs_data TO <lv_field>.
      ENDIF.
      IF <lv_field> IS ASSIGNED.
        read_value( CHANGING cs_data = <lv_field> ).
      ELSE.
        skip_value( ).
      ENDIF.
      IF more( `}` ) = abap_false.
        EXIT.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD read_array.
    DATA lo_table TYPE REF TO cl_abap_tabledescr.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.
    lo_table ?= io_type.
    IF lo_table->table_kind <> cl_abap_tabledescr=>tablekind_std.
      fail( `Only standard tables are supported` ).
    ENDIF.
    ASSIGN cs_data TO <lt_data>.
    CLEAR <lt_data>.
    IF peek( ) = `n`.
      IF read_literal( ) <> `null`.
        fail( `Array expected` ).
      ENDIF.
      RETURN.
    ENDIF.
    enter( `[` ).
    IF peek( ) = `]`.
      more( `]` ).
      RETURN.
    ENDIF.
    DO.
      APPEND INITIAL LINE TO <lt_data> ASSIGNING <ls_row>.
      read_value( CHANGING cs_data = <ls_row> ).
      IF more( `]` ) = abap_false.
        EXIT.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD read_field.
    DATA lo_elem TYPE REF TO cl_abap_elemdescr.
    DATA lv_text TYPE string.
    DATA lv_quoted TYPE abap_bool.
    CLEAR cv_data.
    IF peek( ) = `"`.
      lv_text = read_string( ).
      lv_quoted = abap_true.
    ELSE.
      lv_text = read_literal( ).
      IF lv_text = `null`.
        RETURN.
      ENDIF.
    ENDIF.
    lo_elem ?= io_type.
    CASE io_type->type_kind.
      WHEN cl_abap_typedescr=>typekind_string.
        cv_data = lv_text.
      WHEN cl_abap_typedescr=>typekind_char.
        IF lv_quoted = abap_false AND lv_text = `true`.
          lv_text = `X`.
        ELSEIF lv_quoted = abap_false AND lv_text = `false`.
          CLEAR lv_text.
        ENDIF.
        IF strlen( lv_text ) > lo_elem->output_length.
          fail( `Text too long` ).
        ENDIF.
        cv_data = lv_text.
      WHEN cl_abap_typedescr=>typekind_num.
        IF lv_text IS INITIAL OR lv_text CN '0123456789' OR strlen( lv_text ) > lo_elem->output_length.
          fail( `Digits expected` ).
        ENDIF.
        cv_data = lv_text.
      WHEN cl_abap_typedescr=>typekind_int OR cl_abap_typedescr=>typekind_packed.
        IF is_decimal( iv_text     = lv_text
                       iv_decimals = io_type->decimals ) = abap_false.
          fail( `Number expected` ).
        ENDIF.
        TRY.
            cv_data = lv_text.
          CATCH cx_root.
            fail( `Number too large` ).
        ENDTRY.
      WHEN OTHERS.
        fail( `Unsupported ABAP type` ).
    ENDCASE.
  ENDMETHOD.

  METHOD is_decimal.
    DATA lv_text TYPE string.
    DATA lv_whole TYPE string.
    DATA lv_fraction TYPE string.
    lv_text = iv_text.
    IF lv_text IS NOT INITIAL AND lv_text(1) = `-`.
      lv_text = lv_text+1.
    ENDIF.
    SPLIT lv_text AT `.` INTO lv_whole lv_fraction.
    IF lv_whole IS INITIAL OR lv_whole CN '0123456789' OR lv_fraction CN '0123456789'.
      RETURN.
    ENDIF.
    IF lv_text CS `.` AND lv_fraction IS INITIAL.
      RETURN.
    ENDIF.
    IF strlen( lv_fraction ) <= iv_decimals.
      result = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD stringify.
    write( EXPORTING is_data = is_data
           CHANGING  cv_json = result ).
  ENDMETHOD.

  METHOD write.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA ls_component TYPE abap_compdescr.
    DATA lv_name TYPE string.
    DATA lv_separator TYPE string.
    DATA lv_text TYPE string.
    FIELD-SYMBOLS <lv_field> TYPE any.
    FIELD-SYMBOLS <lt_data> TYPE ANY TABLE.
    lo_type = cl_abap_typedescr=>describe_by_data( is_data ).
    CASE lo_type->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        lo_struct ?= lo_type.
        CONCATENATE cv_json `{` INTO cv_json.
        LOOP AT lo_struct->components INTO ls_component.
          ASSIGN COMPONENT ls_component-name OF STRUCTURE is_data TO <lv_field>.
          lv_name = to_lower( ls_component-name ).
          CONCATENATE cv_json lv_separator `"` lv_name `":` INTO cv_json.
          write( EXPORTING is_data = <lv_field>
                 CHANGING  cv_json = cv_json ).
          lv_separator = `,`.
        ENDLOOP.
        CONCATENATE cv_json `}` INTO cv_json.
      WHEN cl_abap_typedescr=>kind_table.
        ASSIGN is_data TO <lt_data>.
        CONCATENATE cv_json `[` INTO cv_json.
        LOOP AT <lt_data> ASSIGNING <lv_field>.
          CONCATENATE cv_json lv_separator INTO cv_json.
          write( EXPORTING is_data = <lv_field>
                 CHANGING  cv_json = cv_json ).
          lv_separator = `,`.
        ENDLOOP.
        CONCATENATE cv_json `]` INTO cv_json.
      WHEN cl_abap_typedescr=>kind_elem.
        CASE lo_type->type_kind.
          WHEN cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_char
              OR cl_abap_typedescr=>typekind_num.
            lv_text = quote( is_data ).
          WHEN cl_abap_typedescr=>typekind_int.
            lv_text = number_text( is_data ).
          WHEN cl_abap_typedescr=>typekind_packed.
            lv_text = number_text( is_data ).
            CONCATENATE `"` lv_text `"` INTO lv_text.
          WHEN OTHERS.
            RAISE EXCEPTION TYPE zapi_cx_error
              EXPORTING
                iv_text = 'Unsupported ABAP type'.
        ENDCASE.
        CONCATENATE cv_json lv_text INTO cv_json.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zapi_cx_error
          EXPORTING
            iv_text = 'Unsupported ABAP type'.
    ENDCASE.
  ENDMETHOD.

  METHOD number_text.
    DATA lv_last TYPE i.
    result = iv_number.
    CONDENSE result NO-GAPS.
    lv_last = strlen( result ) - 1.
    IF lv_last > 0 AND result+lv_last(1) = `-`.
      result = result(lv_last).
      CONCATENATE `-` result INTO result.
    ENDIF.
  ENDMETHOD.

  METHOD quote.
    DATA lv_cr TYPE c LENGTH 1.
    lv_cr = cl_abap_char_utilities=>cr_lf.
    result = iv_text.
    REPLACE ALL OCCURRENCES OF `\` IN result WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN result WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN result WITH `\n`.
    REPLACE ALL OCCURRENCES OF lv_cr IN result WITH `\r`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN result WITH `\t`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>backspace IN result WITH `\b`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>form_feed IN result WITH `\f`.
    CONCATENATE `"` result `"` INTO result.
  ENDMETHOD.
ENDCLASS.
