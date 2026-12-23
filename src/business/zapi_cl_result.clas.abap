CLASS zapi_cl_result DEFINITION PUBLIC CREATE PROTECTED
  GLOBAL FRIENDS zapi_cl_session.
  PUBLIC SECTION.
    DATA pending TYPE abap_bool READ-ONLY.
    DATA is_error TYPE abap_bool READ-ONLY.
    DATA message TYPE string READ-ONLY.
ENDCLASS.

CLASS zapi_cl_result IMPLEMENTATION.
ENDCLASS.
