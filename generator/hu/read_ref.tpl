          IF wire->take( ',"io_@FIELD@":{"operation":' ) = abap_true.
            raw = wire->text( 4 ).
            IF raw IS INITIAL OR raw CN '0123456789' OR raw(1) = '0'.
              RETURN.
            ENDIF.
            op-source_index = raw.
            READ TABLE slots INDEX op-source_index INTO created.
            IF sy-subrc <> 0 OR created IS NOT BOUND.
              RETURN.
            ENDIF.
            IF wire->take( ',"field":"@FIELD@"}' ) = abap_false.
              RETURN.
            ENDIF.
            ref = created->ref_@FIELD@( ).
            CLEAR created.
          ELSEIF wire->take( ',"iv_@FIELD@":' ) = abap_true.
            op-@FIELD@ = wire->text( @WIDTH@ ).
          ELSE.
            RETURN.
          ENDIF.
