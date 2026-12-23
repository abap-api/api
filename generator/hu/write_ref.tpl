          IF op-source_index > 0.
            body = body && ',"io_@FIELD@":{"operation":"' && |{ op-source_index }| && '","field":"@FIELD@"}'.
          ELSE.
            body = body && ',"iv_@FIELD@":' && zapi_cl_wire=>quote( |{ op-@FIELD@ }| ).
          ENDIF.
