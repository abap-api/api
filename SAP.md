# SAP integration preview

This code has not been activated or executed in an SAP system. No service is activated by installation. Use an isolated development system and test data before considering production use.

## Client selection

```abap
DATA api TYPE REF TO zapi_if_business.
api = zapi_cl_business=>destination( 'ZAPI_TEST' ).
```

On Standard ABAP use an SM59 HTTPS destination including the service path. On BTP use a destination with the endpoint URL and supported authentication. For an S/4 communication arrangement, pass the communication scenario and outbound service ID explicitly.

```abap
DATA transport TYPE REF TO zapi_cl_destination.
CREATE OBJECT transport EXPORTING iv_name = 'Z_SCENARIO' iv_service = 'Z_SERVICE'.
api = zapi_cl_business=>remote( transport ).
```

Keep destination names in trusted server configuration. Configure TLS, endpoint allowlisting and identity propagation in the destination. The sample expects JSON over POST and HTTP 200 for a batch response, including business errors. An interrupted or malformed response leaves commit status unknown. Reconcile it in SAP before resubmission. No automatic replay, cookie session or CSRF token negotiation is implemented.

## Embedded execution

```abap
api = zapi_cl_business=>embedded( ).
```

The Standard implementation requires classic logistics components. Material lookup reads MAKT and aggregates MARD unrestricted-use stock by plant. Test short material numbers only, SAP internal units, authorizations and plant selection. The example uses plant and material group checks. Enforce all additional business and stock visibility rules of the installation in a customer implementation before granting access.

The HU path uses BAPI_HU_CREATE and BAPI_HU_PACK. For a reference to a new HU the plant is inherited. When packing an existing HU pass iv_werks explicitly. Batch-managed materials, serial numbers, storage-location-specific packing, EWM and extended material numbers are outside this preview.

**A write batch owns the entire current SAP LUW**, including earlier uncommitted changes. Call it only from a clean dedicated LUW. Do not call from RAP behavior implementations, update tasks or a caller-owned transaction. HU buffers are reset at batch boundaries. Confirm the combination supports packing before commit on the actual SAP release.

The generic Cloud branch can run on BTP without a local S/4 system. Without an injected backend, embedded calls return an error. For local S/4 Cloud use a release-specific implementation of zapi_if_batch via `api = zapi_cl_business=>embedded( backend )`. For remote SAP use the destination client. No local RAP HU mapping is shipped.

## Inbound service

Create a concrete subclass of zapi_cl_http_service for your system. Its authorized_backend method must return an initial reference for unauthorized callers. For permitted callers return a server-selected executor that enforces per-operation and plant restrictions. Never accept a destination, class name or backend choice from the request. The dispatcher checks the decoded operations and references before invoking that executor.

Bind the subclass to an authenticated ICF service on Standard or an HTTP service and inbound communication arrangement in Cloud. Use HTTPS, least privilege and request-size limits. Preserve the platform's request forgery protections. No anonymous access, mock destination or privileged technical user is provisioned here.

## Integration checklist

1. Activate the selected distribution in a sandbox. Check the HTTP method signatures, BAPI structures, SAP authorizations and destination configuration there.
2. Check unauthenticated and unauthorized requests, wrong verbs and content types. Confirm they cause no business operations.
3. Read a known material with and without a plant filter and compare with authorized stock in SAP.
4. Create and pack one test HU. Confirm one persisted HU and the correct quantity in a separate session.
5. Repeat with zero quantity on the last item. Verify that neither HU nor item was persisted, check the update log and ensure the next request has clean buffers.
6. Verify unknown commit outcome handling in a controlled test, without automatically repeating the write.
