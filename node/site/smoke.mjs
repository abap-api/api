import assert from 'node:assert/strict';
import {run} from './demo.mjs';
for (const mode of [true,false]) {
  const success = await run('4711',10,mode);
  assert.ok(success.number);
  assert.deepEqual(success.stocks,[120,48]);
  const failure = await run('4712',0,mode);
  assert.ok(failure.error);
  assert.equal(failure.number,'');
  if (mode) {
    assert.equal(success.request.operations.length,3);
    assert.equal(failure.stored,0);
  }
}
