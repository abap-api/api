# ABAP API

[Try the interactive demo](https://abap-api.github.io/api/) · [Add a business object](https://github.com/abap-api/api/tree/main/generator)

One abapGit repository for technical utilities and business objects. The installation branch selects the ABAP platform. The factory selects direct mock execution or a remote client.

**Status** — Material lookup, HU creation and packing can share one transaction. The generated ABAP client and dispatcher are tested over HTTP using Node.js. See the [SAP integration preview](SAP.md) for destination clients, HTTP service base classes and the experimental Standard ABAP batch executor. These adapters require SAP-side verification and configuration.

## Installation branches

| Branch | Target | Platform packages |
| --- | --- | --- |
| [standard](https://github.com/abap-api/api/tree/standard) | Standard ABAP, targeting 7.02 and later | Standard implementations |
| [cloud](https://github.com/abap-api/api/tree/cloud) | ABAP Cloud | Cloud implementations |

In abapGit, select the branch for your system and a short root package name such as ZAPI. Both distributions include the shared packages. Install only one variant per namespace.

## Development

Make changes on [main](https://github.com/abap-api/api/tree/main). It contains both platform variants, which may define the same ABAP object names. Use the generated branches for installation.

| Source under src/ | Purpose |
| --- | --- |
| technical/{common,standard,cloud} | Technical utilities and platform adapters |
| business | Business interfaces, types and factory |
| embedded/{standard,cloud} | Local SAP implementations |
| remote | Remote clients |
| server/{common,standard,cloud} | Shared dispatcher and platform HTTP handlers |
| mock | Test data and mock implementations |

Pull requests validate both distributions. A push to main publishes changed trees to both installation branches in one atomic push. Each branch has its own history. Generated commits identify the source commit on main. Direct edits to installation branches will be replaced on the next build.

Run `bash generator/build.sh standard` or `bash generator/build.sh cloud` from the repository root to build a Git tree from HEAD without changing your checkout. Inspect the result with `git ls-tree -r <tree-id>`. CI checks the package layout, XML and ABAP syntax, then runs the transpiled ABAP Unit tests. SAP system activation is still unverified.

## Create and pack a handling unit

Use the same [HU interface](src/business/zapi_if_sd_hu.intf.abap) for immediate calls and queued operations.

```abap
DATA api TYPE REF TO zapi_if_business.
DATA hu TYPE REF TO zapi_cl_hu_create_result.
DATA result TYPE REF TO zapi_cl_result.
DATA exidv TYPE zapi_if_types=>ty_exidv.

api = zapi_cl_business=>mock( ).
api->begin( ).
hu = api->sd_hu( )->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
api->sd_hu( )->pack_material(
  io_exidv    = hu->ref_exidv( )
  iv_matnr    = '4711'
  iv_quantity = 10
  iv_unit     = 'ST' ).
result = api->commit( ).

IF result->is_error = abap_false.
  exidv = hu->exidv.
  " Add another item immediately using the known number.
  result = api->sd_hu( )->pack_material(
    iv_exidv    = exidv
    iv_matnr    = '4712'
    iv_quantity = 1
    iv_unit     = 'ST' ).
ENDIF.
```

- Supply exactly one of `iv_exidv` (number) and `io_exidv` (typed handle). A handle must point to an earlier create in the same active transaction. Use the number after commit.
- Results are pending until commit or rollback. Check `result->is_error` and `result->message` after commit. A failed operation cancels the entire batch. Call `api->rollback( )` to discard a pending batch.
- Each mock instance owns its data. It validates required fields, HU existence and positive quantities. It does not simulate SAP customizing, inventory or locking.

## Try the generated HU client and dispatcher

Use this initialization in place of `api = zapi_cl_business=>mock( )` in the example above.

```abap
DATA transport TYPE REF TO zapi_cl_hu_loopback.
CREATE OBJECT transport.
api = zapi_cl_business=>remote( transport ).
```

The loopback passes JSON to the generated dispatcher in memory. One commit sends the entire batch. The client converts the reference to a one-based operation number and the field name. The dispatcher recreates the typed handle for that request and calls the same HU interface. The server owns the executor.

For an HTTP deployment, implement [zapi_if_transport](src/remote/zapi_if_transport.intf.abap) for your destination. On the backend, pass the authenticated request body and a server-selected executor to [zapi_cl_dispatch](src/server/common/zapi_cl_dispatch.clas.abap). Handle authorization before dispatch. A lost response can leave the outcome unknown. Do not retry a posting automatically.

### Regeneration on main

Mark a business interface with `"! @business`, declare its result fields and run the generator. It creates the factory, session, operation and reference types, typed result classes, batch routing, codecs, remote client and dispatcher. Mock and SAP behavior remain application code.

```sh
python3 generator/generate.py
python3 generator/generate.py --check
```

See the [generator guide](https://github.com/abap-api/api/tree/main/generator) for the supported ABAP subset and a complete example.

### Use two results in one call

```abap
DATA mat TYPE REF TO zapi_cl_mm_mat_read_result.
api->begin( ).
mat = api->mm_mat( )->read( iv_matnr = '4711' ).
hu = api->sd_hu( )->create( iv_vhilm = 'PAL' iv_werks = '1000' ).
api->sd_hu( )->pack_material(
  io_matnr = mat->ref_matnr( ) io_exidv = hu->ref_exidv( )
  iv_quantity = 10 iv_unit = 'ST' ).
result = api->commit( ).
```
