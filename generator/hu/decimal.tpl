          raw = wire->text( 27 ).
          IF zapi_cl_wire=>valid_quantity( raw ) = abap_false.
            RETURN.
          ENDIF.
          op-@KEY@ = raw.
