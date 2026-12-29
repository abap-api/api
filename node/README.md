# Test both distributions

Run from the root of a main checkout with Node.js 22 or later. Each check builds the
committed HEAD, runs abaplint on the selected platform and runs ABAP Unit via the transpiler.

```sh
npm ci --prefix node --ignore-scripts
bash node/check.sh standard
bash node/check.sh cloud
```

Each check runs, in this order:

1. abaplint on the installation tree: strict v702 with a modelled ECC dictionary for `standard` ([sap702/](sap702/)), ABAP Cloud for `cloud`, plus the abapGit file rules (BOM, indentation, test class metadata).
2. The transpiler and the ABAP Unit tests of the shared code. The classes that need an SAP system are moved out; the local implementations of the business interfaces are replaced by ones that raise.
3. [http.mjs](http.mjs): the transpiled ABAP client against the transpiled ABAP dispatcher over a real HTTP connection on a system-assigned loopback port, then requests an ABAP client would never write (other member order, numbers as numbers, escapes, unknown members), repeated request ids, a rolled-back write and refusals.

The ABAP runtime classes come from the [open-abap-core](https://github.com/open-abap/open-abap-core) commit pinned in core.rev. Set OPEN_ABAP_CORE to an absolute path of a local Git checkout containing that commit for offline checks.

`bash node/site/build.sh` builds the demo page into node/public and runs its scenarios twice: on the transpiled modules and on the browser bundle without Node's Buffer.

No SAP communication, authorization, update task or commit is exercised here. Work through the [checklist](../SAP.md) on a system before deploying.
