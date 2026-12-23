INTERFACE zapi_if_business PUBLIC.
  METHODS sd_hu RETURNING VALUE(result) TYPE REF TO zapi_if_sd_hu.
  METHODS begin RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
  METHODS commit RETURNING VALUE(result) TYPE REF TO zapi_cl_result.
  METHODS rollback.
ENDINTERFACE.
