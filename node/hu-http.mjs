// Exercise the generated ABAP objects on both sides of a real HTTP connection.
import assert from "node:assert/strict";
import {createServer} from "node:http";
import {once} from "node:events";
import {resolve} from "node:path";
import {pathToFileURL} from "node:url";
await import(pathToFileURL(resolve("out/init.mjs")));
const {Classes, types} = globalThis.abap;
const obj = value => new types.ABAPObject().set(value);
const mock = await new Classes.ZAPI_CL_MOCK_BATCH().constructor_();
const dispatch = async body => (await Classes.ZAPI_CL_DISPATCH.dispatch({
  iv_body: new types.String().set(body), io_executor: obj(mock)
})).get();
const requests = [];
const server = createServer(async (req, res) => {
  try {
    assert.equal(req.method, "POST");
    assert.equal(req.url, "/sd_hu");
    req.setEncoding("utf8");
    let body = "";
    for await (const chunk of req) body += chunk;
    requests.push(JSON.parse(body));
    const reply = await dispatch(body);
    JSON.parse(reply);
    res.setHeader("content-type", "application/json");
    res.end(reply);
  } catch (e) {
    res.writeHead(500).end(String(e));
  }
});
server.listen(0, "127.0.0.1");
await once(server, "listening");
try {
  const url = "http://127.0.0.1:" + server.address().port + "/sd_hu";
  const transport = {
    async zapi_if_transport$post({iv_body, ev_body}) {
      const res = await fetch(url, {method: "POST", body: iv_body.get(),
        headers: {"content-type": "application/json"}});
      const data = await res.text();
      assert.equal(res.status, 200, data);
      ev_body.set(data);
    }
  };
  const api = (await Classes.ZAPI_CL_BUSINESS.remote({io_transport: obj(transport)})).get();
  const hu = (await api.zapi_if_business$sd_hu()).get();
  const create = async () => (await hu.zapi_if_sd_hu$create({iv_vhilm: 'PAL', iv_werks: '1000'})).get();
  const pack = async (target, qty) => (await hu.zapi_if_sd_hu$pack_material({
    ...target, iv_matnr: 'A "B" \\ C', iv_quantity: qty, iv_unit: 'ST'
  })).get();
  await api.zapi_if_business$begin();
  const first = await create();
  const second = await create();
  await pack({io_exidv: await first.ref_exidv()}, 1.125);
  assert.equal(requests.length, 0);
  const result = (await api.zapi_if_business$commit()).get();
  assert.equal(result.is_error.get(), ' ', result.message.get());
  assert.equal(requests.length, 1);
  assert.deepEqual(requests[0].operations[2].io_exidv, {operation:"1",field:"exidv"});
  const item = mock.sd_hu.get().items.array()[0].get();
  assert.equal(item.iv_exidv.get(), first.exidv.get());
  assert.equal(item.iv_matnr.get().trim(), 'A "B" \\ C');
  assert.equal(item.iv_quantity.get(), 1.125);
  const direct = await pack({iv_exidv: second.exidv}, 2);
  assert.equal(direct.is_error.get(), ' ', direct.message.get());
  assert.equal(mock.sd_hu.get().items.array()[1].get().iv_exidv.get(), second.exidv.get());
  await api.zapi_if_business$begin();
  const bad = await create();
  await pack({io_exidv: await bad.ref_exidv()}, 0);
  const failed = (await api.zapi_if_business$commit()).get();
  assert.equal(failed.is_error.get(), 'X');
  assert.match(failed.message.get(), /quantity/);
  assert.equal(bad.exidv.get().trim(), "");
  const mismatch = await pack({iv_exidv:first.exidv, iv_werks:"2000"}, 1);
  assert.equal(mismatch.is_error.get(), 'X');
  assert.match(mismatch.message.get(), /Plant/);
  const valid = JSON.stringify(requests[0]);
  for (const invalid of [valid + "!", valid.slice(0,-2), valid.replace('"1"', '"4"'),
      valid.replace('"create"', '"delete"'), valid.replace('1000','10000'),
      valid.replace('1.125','1.1234'), valid.replace('"exidv"', '"other"')]) {
    assert.notEqual(invalid, valid);
    assert.ok(JSON.parse(await dispatch(invalid)).error, invalid);
  }
  assert.equal(mock.sd_hu.get().headers.array().length, 2);
  assert.equal(mock.sd_hu.get().items.array().length, 2);
  transport.zapi_if_transport$post = async ({ev_body}) => ev_body.set('{"results":[]}');
  const malformed = await create();
  assert.equal(malformed.is_error.get(), 'X');
  assert.match(malformed.message.get(), /unknown/);
  console.log("HU HTTP batch, direct packing, rollback and wire validation passed");
} finally {
  server.close();
}
