# SAP integration

This code has not been activated or executed on an SAP system. Installation activates no service. Use a sandbox and test data first, and work through the checklist at the end.

## Calling the system itself

```abap
hu = zapi_cl_hu=>embedded( ).
materials = zapi_cl_material=>embedded( ).
```

The Standard variant needs the classic logistics components.

- **Handling units** use `BAPI_HU_CREATE` (header and items in one call) and `BAPI_HU_PACK` (one call per item). Messages of type E, A and X of the return table, and messages the modules raise, become `zapi_cx_error`. The material number goes through `CONVERSION_EXIT_MATN1_INPUT` and into the long material field where the BAPI structure has one. Units are SAP internal units. Batches and storage locations are passed through; serial numbers, EWM and nested handling units are not covered.
- **The API never commits.** The handling unit modules keep their state in the function group until the LUW ends. After `zapi_cx_error`, roll back (`BAPI_TRANSACTION_ROLLBACK`) before the next call; after a call that returned, commit (`BAPI_TRANSACTION_COMMIT`) when your own changes are complete.
- **Materials** read `MARA`, `MAKT` in the logon language and the unrestricted-use stock of `MARD` per plant. The material group is checked with `M_MATE_WGR`, each plant with `M_MATE_WRK`. Enforce further visibility rules of your installation in your own implementation of `zapi_if_material`.

## Calling another system

```abap
DATA transport TYPE REF TO zapi_cl_destination.
CREATE OBJECT transport
  EXPORTING
    iv_name = 'ZAPI_TEST'.
hu = zapi_cl_hu=>remote( transport ).
```

On Standard ABAP the name is an SM59 HTTPS destination including the service path. On ABAP Cloud it is a destination of the destination service, or with `iv_service` a communication scenario and its outbound service. Keep the name in trusted configuration; configure TLS and the identity of the caller in the destination.

A missing or malformed answer raises `zapi_cx_unknown` with the request id. Repeating the call with that id is safe: the server posts a request id once (see the README). No cookie session and no CSRF token negotiation are implemented.

## Serving the API

Create a subclass of `zapi_cl_http_service` and register in it what the authenticated caller may use:

```abap
CLASS zcl_my_api DEFINITION PUBLIC FINAL INHERITING FROM zapi_cl_http_service CREATE PUBLIC.
  PROTECTED SECTION.
    METHODS register REDEFINITION.
ENDCLASS.

CLASS zcl_my_api IMPLEMENTATION.
  METHOD register.
    DATA handler TYPE REF TO zapi_cl_hu_handler.
    AUTHORITY-CHECK OBJECT 'ZAPI_HU' ID 'ACTVT' FIELD '01'.   " your own object
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    CREATE OBJECT handler
      EXPORTING
        io_backend = zapi_cl_hu=>embedded( ).
    io_dispatch->register( iv_object  = `hu`
                           io_handler = handler ).
  ENDMETHOD.
ENDCLASS.
```

What is not registered cannot be called. Choose the backend on the server; never take a class, a destination or a backend from the request. For restrictions per plant or per operation, pass your own implementation of the business interface that checks and then delegates.

Bind the subclass to an ICF service with logon on Standard, or to an HTTP service with an inbound communication arrangement on ABAP Cloud. Use HTTPS, least privilege and a request size limit (the JSON reader stops at 1,048,576 characters). The service accepts `POST` with a JSON content type and answers 405 or 415 otherwise.

**One request is one LUW.** A write runs like this:

1. The request id is inserted into table `ZAPI_REQUEST`. A second request with the same id waits on that row.
2. The operation runs.
3. The answer is stored in the row and committed together with the posting (`BAPI_TRANSACTION_COMMIT` with wait). On an error everything is rolled back, the row included, so the id stays free.

A repeated id of the same user and the same operation gets the stored answer. An id of another user or another operation is refused. The table is never cleaned up: delete rows older than the period in which your clients repeat requests (`CREATED_AT` is a UTC time stamp).

## Checklist for the first system

1. Activate the selected branch in a sandbox. Activation is the first real syntax check of the SAP-specific classes: the BAPI structures, the HTTP interfaces and the table.
2. Call the service without logon, without authorization, with a wrong verb and a wrong content type. Nothing may be posted.
3. Read a known material with and without a plant and compare with the stock in SAP.
4. Create one handling unit with items through the service. Confirm in a separate session that exactly one exists with the right content.
5. Repeat the request with the same `request_id`. Confirm the same answer and still one handling unit.
6. Send a request whose last item has quantity 0. Confirm that no handling unit and no row in `ZAPI_REQUEST` exist afterwards, and that the same id can then be used for a valid request.
7. Call `embedded( )` twice in one session with a rollback after a refused call, to confirm the function group state is clean on your release.
