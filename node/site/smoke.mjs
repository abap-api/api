import assert from "node:assert/strict";
// Run once on the transpiled modules and once on the browser bundle, which must not
// need what only Node has.
const bundled = process.argv[2] !== "./demo.mjs";
if (bundled) delete globalThis.Buffer;
const {run} = await import(process.argv[2]);
for (const remote of [true, false]) {
  const success = await run("4711", 10, remote, false);
  assert.ok(success.number);
  assert.equal(success.description, "Hex bolt M8");
  assert.equal(success.stored, 1);
  const failure = await run("4712", 0, remote, false);
  assert.match(failure.error, /Item 1/);
  assert.equal(failure.number, undefined);
  assert.equal(failure.stored, 0);
  if (remote) {
    assert.equal(success.exchanges.length, 1);
    assert.equal(success.exchanges[0].request.data.items.length, 1);
    assert.equal(success.commits, 1);
    assert.equal(failure.rollbacks, 1);
  }
}
const repeated = await run("4711", 10, true, true);
assert.equal(repeated.exchanges.length, 2);
assert.ok(repeated.exchanges[0].lost);
assert.equal(repeated.exchanges[0].request.request_id, repeated.exchanges[1].request.request_id);
assert.equal(repeated.unknown, repeated.exchanges[0].request.request_id);
assert.deepEqual(repeated.exchanges[0].reply, repeated.exchanges[1].reply);
assert.equal(repeated.stored, 1);
assert.equal(repeated.commits, 1);
assert.equal(repeated.number, repeated.exchanges[1].reply.data.exidv);
console.log(`Demo${bundled ? " (browser bundle)" : ""}: direct, remote, rejected and repeated request passed`);
