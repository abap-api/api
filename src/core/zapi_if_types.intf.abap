"! Field types the business objects share.
INTERFACE zapi_if_types PUBLIC.
  "! Identifies one write request. A repeated id is answered from the record of the first one.
  TYPES ty_request_id TYPE c LENGTH 32.
  TYPES ty_matnr TYPE c LENGTH 40.
  TYPES ty_werks TYPE c LENGTH 4.
  TYPES ty_lgort TYPE c LENGTH 4.
  TYPES ty_charg TYPE c LENGTH 10.
  "! Unit of measure in the internal SAP format
  TYPES ty_unit TYPE c LENGTH 3.
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES:
    "! One message of a backend: the fields of BAPIRET2 a caller needs
    BEGIN OF ty_message,
      type   TYPE c LENGTH 1,
      id     TYPE c LENGTH 20,
      number TYPE n LENGTH 3,
      text   TYPE c LENGTH 220,
      v1     TYPE c LENGTH 50,
      v2     TYPE c LENGTH 50,
      v3     TYPE c LENGTH 50,
      v4     TYPE c LENGTH 50,
    END OF ty_message.
  TYPES ty_messages TYPE STANDARD TABLE OF ty_message WITH DEFAULT KEY.
ENDINTERFACE.
