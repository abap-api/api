# ABAP API

[Try the interactive demo](https://abap-api.github.io/api/) · [Add a business object](#add-a-business-object) · [SAP integration](SAP.md)

Business operations of an SAP system behind one ABAP interface per business object. The same call runs on the system itself, against a mock, or over HTTP against another system.

**Status** — Handling units (create with items, pack) and material lookup. The shared code and the Standard variant are written in ABAP 7.02 syntax. Everything is tested without an SAP system: strict 7.02 and ABAP Cloud syntax checks, ABAP Unit through a transpiler, and the ABAP client against the ABAP server over a real HTTP connection. **Nothing here has been activated or run on an SAP system yet.** Read [SAP.md](SAP.md) before a first installation.

## Create a handling unit with its content

One operation is one business action: one structure in, one structure out. It succeeds as a whole or raises.

```abap
DATA hu TYPE REF TO zapi_if_hu.
DATA request TYPE zapi_if_hu=>ty_create_request.
DATA item TYPE zapi_if_hu=>ty_item.
DATA created TYPE zapi_if_hu=>ty_create_response.
DATA error TYPE REF TO zapi_cx_error.

hu = zapi_cl_hu=>mock( ).            " or embedded( ), or remote( transport )

request-vhilm = 'PAL'.
request-werks = '1000'.
item-matnr    = '4711'.
item-quantity = 10.
item-unit     = 'ST'.
APPEND item TO request-items.

TRY.
    created = hu->create( request ).
    " created-exidv is the number of the new handling unit
  CATCH zapi_cx_error INTO error.
    " error->get_text( ) is the first error, error->messages holds all messages
  CATCH zapi_cx_unknown.
    " only a remote call raises this, see below
ENDTRY.
```

| Factory | What runs |
| --- | --- |
| `zapi_cl_hu=>embedded( )` | The SAP modules of this system. |
| `zapi_cl_hu=>mock( )` | Handling units in memory, each instance its own. Validates required fields and quantities; it does not simulate customizing, stock or locks. |
| `zapi_cl_hu=>remote( transport )` | A server, through an implementation of [zapi_if_transport](src/core/zapi_if_transport.intf.abap) such as `zapi_cl_destination`. |
| `zapi_cl_hu=>loopback( )` | The mock behind the JSON protocol, without a network. For tests. |

`zapi_cl_material` has the same four methods for [zapi_if_material](src/material/zapi_if_material.intf.abap).

## Who commits

- **Local (`embedded`)**: the API never commits and never rolls back. The caller owns the LUW: commit after a call that returned, roll back after one that raised. A call can therefore be combined with other changes of the caller in one LUW.
- **Remote**: the server runs one request as one LUW. It commits when the operation returned and rolls back when it raised. The client has nothing to commit.

## Errors and repetition

- `zapi_cx_error` — the operation was refused. Nothing was changed. `messages` holds every message of the SAP modules (type, id, number, text, variables).
- `zapi_cx_unknown` — only from a remote call: no valid answer arrived, so the outcome is open. The exception carries the `request_id` of the attempt. Repeat the same call with that id:

```abap
DATA unknown TYPE REF TO zapi_cx_unknown.
TRY.
    created = hu->create( request ).
  CATCH zapi_cx_unknown INTO unknown.
    created = hu->create( is_request    = request
                          iv_request_id = unknown->request_id ).
ENDTRY.
```

The server records the answer of a write under its request id in the same LUW as the posting. A repeated id returns the recorded answer and posts nothing. If the first attempt never reached the server, the repetition is the first execution. Keep the id (for example in your own document) when the repetition happens later than the call.

## The protocol

One JSON POST per operation. Members are named after the ABAP components; unknown members are ignored, missing ones stay initial. Quantities are written as strings and read from strings or numbers.

```json
{"version": 1, "operation": "hu.create", "request_id": "5F1C…", "data":
  {"vhilm": "PAL", "werks": "1000", "items": [{"matnr": "4711", "quantity": "10.000", "unit": "ST"}]}}
```

```json
{"status": "ok", "data": {"exidv": "00000000001000000001"}}
{"status": "error", "messages": [{"type": "E", "id": "HUFUNCTIONS", "number": "101", "text": "…"}]}
```

HTTP status 200 carries every answer of the API, including refusals. A write needs a `request_id` of up to 32 characters; a read needs none. Any client that speaks HTTP and JSON can call the server.

## Installation branches

| Branch | Target | Syntax |
| --- | --- | --- |
| [standard](https://github.com/abap-api/api/tree/standard) | Standard ABAP, 7.02 and later | ABAP 7.02 throughout |
| [cloud](https://github.com/abap-api/api/tree/cloud) | ABAP Cloud | Shared code in 7.02 syntax; the classes under core/cloud use what ABAP Cloud requires (strict SQL, released APIs) |

In abapGit, select the branch for your system and a short root package name such as ZAPI. Install only one variant per namespace. The Cloud branch has no local implementation of the business objects (there is no released API this repository could call on every system): use it as a client of a remote system, or pass your own implementation of the interface.

## Development

Make changes on [main](https://github.com/abap-api/api/tree/main). It contains both platform variants, which define the same class names. A push to main publishes both installation branches; direct edits there are replaced on the next build.

| Source under src/ | Purpose |
| --- | --- |
| core | Types, exceptions, JSON, the client and server side of the protocol |
| core/{standard,cloud} | Destination client, HTTP service base class, the LUW of a write request, BAPI helpers |
| hu, material | One package per business object: interface, factory, mock, remote client, server handler |
| hu/{standard,cloud}, material/{standard,cloud} | The implementation on the system itself |

`bash build/build.sh standard` (or `cloud`) builds the Git tree of an installation branch from HEAD without changing the checkout. See [node/](node/) for the checks.

## Add a business object

Everything is written by hand; there is no generator. For an object `order`:

1. `zapi_if_order` — the request and response structures and one method per operation, `RAISING zapi_cx_error zapi_cx_unknown`. A write takes `iv_request_id TYPE zapi_if_types=>ty_request_id OPTIONAL`. Make an operation as large as the business action: what must succeed together belongs in one request.
2. `zapi_cl_order_mock` — the behaviour without a system.
3. `zapi_cl_order_embedded` in `standard/` and `cloud/` — the SAP modules. Never commit there. Add every function module and table it uses to [node/sap702/contract.json](node/sap702/contract.json).
4. `zapi_cl_order_remote` — one line per operation: ``remote->call( iv_operation = `order.create` iv_write = abap_true … )``.
5. `zapi_cl_order_handler` — parses the request, calls the backend, writes the answer; `is_write` says which actions change data.
6. `zapi_cl_order` — the factory.

[src/material](src/material) is the smallest complete example, [src/hu](src/hu) one with writes. Changing a structure is compatible as long as components are only added.
