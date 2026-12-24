# Add a business object

The generator discovers public interfaces in `src/business/zapi_if_*.intf.abap` marked with `"! @business`. There is no registry. The examples are [material](../src/business/zapi_if_mm_mat.intf.abap) and [handling unit](../src/business/zapi_if_sd_hu.intf.abap).

## 1. Declare the contract

For example, add `src/business/zapi_if_bin.intf.abap` and its normal abapGit interface XML.

```abap
"! @business
INTERFACE zapi_if_bin PUBLIC.
  "! @result label TYPE zapi_if_types=>ty_text
  METHODS read
    IMPORTING VALUE(iv_werks) TYPE zapi_if_types=>ty_werks
    RETURNING VALUE(result) TYPE REF TO zapi_cl_bin_read_result.
ENDINTERFACE.
```

Run `python3 generator/generate.py` from the repository root. Add the generated files to the same commit as the contract.

- The object suffix becomes the factory accessor, e.g. `api->bin( )->read( ... )`. Each method gets its own operation record, here `zapi_if_batch=>ty_bin_read`. Object names and method names must fit generated ABAP identifiers (30 characters including the prefix).
- Use public methods with named `IMPORTING VALUE(iv_name) TYPE zapi_if_types=>ty_name` arguments. Mark optional values with `OPTIONAL`. A generated `has_name` flag preserves omission. For methods without inputs, omit IMPORTING.
- Add one `"! @result field TYPE zapi_if_types=>ty_name` line per output. Return a unique class named `zapi_cl_...` for each result shape. Return `zapi_cl_result` for operations without outputs.
- To accept a value or a reference, pair an optional `iv_field` with `io_field TYPE REF TO zapi_if_ref_field OPTIONAL`. The two options are mutually exclusive. The literal must be non-initial. A producer with an output of the same name and type receives a generated `ref_field( )` getter. The session accepts only earlier producers in the same batch.
- Declare shared types in [zapi_if_types](../src/business/zapi_if_types.intf.abap). Supported declarations are `c length n`, `p length n decimals d`, `i`, `string`, `abap_bool`, structures and standard tables with default key. Define components first. Follow the examples for the exact syntax. The parser accepts this constrained grammar, not arbitrary ABAP or DDIC types.

## 2. Implement behavior

A missing mock returns an explicit error. To provide behavior, add `src/mock/zapi_cl_mock_bin.clas.abap` and its XML, then rerun the generator. The mock router discovers classes by file name. Implement all methods of the object.

```abap
CLASS zapi_cl_mock_bin DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS begin.
    METHODS finish IMPORTING publish TYPE abap_bool.
    METHODS read CHANGING op TYPE zapi_if_batch=>ty_bin_read error TYPE string.
ENDCLASS.
CLASS zapi_cl_mock_bin IMPLEMENTATION.
  METHOD begin.
  ENDMETHOD.
  METHOD read.
    op-out_label = op-iv_werks.
  ENDMETHOD.
  METHOD finish.
  ENDMETHOD.
ENDCLASS.
```

For writes, stage changes at begin. Set error on failure. Only publish staged data when finish receives abap_true. See [the HU mock](../src/mock/zapi_cl_mock_sd_hu.clas.abap). A real SAP backend must implement the batch contract and its own atomicity, authorization and transaction controls.

## 3. Verify

```sh
python3 generator/generate.py --check
npm ci --prefix node --ignore-scripts
# The distribution checks below use the committed HEAD.
bash node/check.sh standard
bash node/check.sh cloud
```

CI also adds a [temporary third object](../node/extension.py) in a disposable tree and compiles and executes it through the same generator. The fixture never ships. When removing a contract, review and remove any obsolete generated objects and their XML as reported by the generator.

## Generated code and wire format

The generated factory and session use an object-qualified operation record per method, one ordered queue and one batch executor. The generated mock router resolves links against earlier results. Remote clients encode reference positions as one-based indices. The dispatcher validates them before invoking the configured executor. A single-object batch uses `<object>/1`. A mixed batch uses `business/1` with an object field per call.

Version 1 accepts compact JSON in declaration order with literal Unicode, escaped quotes and backslashes. Control characters are excluded. Numeric values travel as decimal strings. The limit is 1,000 operations and 1,048,576 characters per message. Coordinate client and server upgrades when a signature or field order changes. No automatic retries or distributed commits.
