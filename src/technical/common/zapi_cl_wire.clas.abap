"! Cursor for the compact, ordered JSON emitted by the generated clients.
"! Only string values with escaped quotes and backslashes are supported.
CLASS zapi_cl_wire DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS constructor IMPORTING body TYPE string.
    METHODS take IMPORTING literal TYPE string RETURNING VALUE(ok) TYPE abap_bool.
    METHODS text IMPORTING max_length TYPE i RETURNING VALUE(value) TYPE string.
    METHODS done RETURNING VALUE(ok) TYPE abap_bool.
    METHODS expect IMPORTING literal TYPE string.
    METHODS reject.
    CLASS-METHODS valid_number IMPORTING VALUE(input) TYPE string digits TYPE i scale TYPE i
      RETURNING VALUE(ok) TYPE abap_bool.
    CLASS-METHODS quote IMPORTING VALUE(input) TYPE string RETURNING VALUE(value) TYPE string.
    DATA failed TYPE abap_bool READ-ONLY.
  PRIVATE SECTION.
    DATA json TYPE string.
    DATA pos TYPE i.
ENDCLASS.

CLASS zapi_cl_wire IMPLEMENTATION.
  METHOD constructor.
    json = body.
    IF strlen( body ) > 1048576.
      failed = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD take.
    DATA size TYPE i.
    size = strlen( literal ).
    IF failed = abap_false AND pos + size <= strlen( json ).
      IF json+pos(size) = literal.
        pos = pos + size.
        ok = abap_true.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD text.
    DATA ch TYPE string.
    IF take( '"' ) = abap_false.
      failed = abap_true.
      RETURN.
    ENDIF.
    WHILE pos < strlen( json ).
      ch = json+pos(1).
      pos = pos + 1.
      IF ch = '"'.
        RETURN.
      ENDIF.
      IF ch = '\'.
        IF pos >= strlen( json ).
          EXIT.
        ENDIF.
        ch = json+pos(1).
        pos = pos + 1.
        IF ch <> '"' AND ch <> '\'.
          EXIT.
        ENDIF.
      ENDIF.
      IF strlen( value ) >= max_length OR ch < ` `.
        EXIT.
      ENDIF.
      CONCATENATE value ch INTO value RESPECTING BLANKS.
    ENDWHILE.
    failed = abap_true.
  ENDMETHOD.

  METHOD done.
    IF failed = abap_false AND pos = strlen( json ).
      ok = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD expect.
    IF take( literal ) = abap_false.
      reject( ).
    ENDIF.
  ENDMETHOD.

  METHOD reject.
    failed = abap_true.
  ENDMETHOD.

  METHOD valid_number.
    DATA whole TYPE string.
    DATA fraction TYPE string.
    DATA negative TYPE abap_bool.
    IF input IS NOT INITIAL AND input(1) = '-'.
      negative = abap_true.
      input = input+1.
    ENDIF.
    SPLIT input AT '.' INTO whole fraction.
    IF whole IS INITIAL OR whole CN '0123456789' OR strlen( whole ) > digits.
      RETURN.
    ENDIF.
    IF digits = 10 AND scale = 0 AND strlen( whole ) = 10.
      IF whole > '2147483648' OR ( whole = '2147483648' AND negative = abap_false ).
        RETURN.
      ENDIF.
    ENDIF.
    IF input CS '.'.
      IF fraction IS INITIAL OR fraction CN '0123456789' OR strlen( fraction ) > scale.
        RETURN.
      ENDIF.
    ENDIF.
    ok = abap_true.
  ENDMETHOD.

  METHOD quote.
    DATA offset TYPE i.
    DO strlen( input ) TIMES.
      offset = sy-index - 1.
      IF input+offset(1) < ` `.
        " The protocol excludes control characters. Never send them as raw JSON.
        value = 'null'.
        RETURN.
      ENDIF.
    ENDDO.
    REPLACE ALL OCCURRENCES OF '\' IN input WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN input WITH '\"'.
    CONCATENATE '"' input '"' INTO value RESPECTING BLANKS.
  ENDMETHOD.
ENDCLASS.
