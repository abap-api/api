# Test both distributions

Run from the root of a main checkout with Node.js 22 or later. Each check builds the
committed HEAD, runs abaplint on the selected platform and runs ABAP Unit via the transpiler.

```sh
npm ci --prefix node --ignore-scripts
bash node/check.sh standard
bash node/check.sh cloud
```

The checks also verify generated files and run hu-http.mjs. This test opens a temporary loopback HTTP listener on a system-assigned port, runs the transpiled client and dispatcher, then closes the listener. It requires no SAP credentials.

The [strict 7.02 checks](sap702/) run on the Standard installation tree before any platform files are replaced. Set OPEN_ABAP_CORE to an absolute path to a local Git checkout containing the pinned revision for offline checks. The Cloud lint step uses a minimal HTTP handler signature.

In the disposable Node/browser test tree, platform code is replaced by explicit error adapters. No SAP communication, authorization, update task or commit is exercised. Run the separate SAP integration checks before deploying.
