# Test both distributions

Run from the root of a main checkout with Node.js 22 or later. Each check builds the
committed HEAD, runs abaplint on the selected platform and runs ABAP Unit via the transpiler.

```sh
npm ci --prefix node --ignore-scripts
bash node/check.sh standard
bash node/check.sh cloud
```
