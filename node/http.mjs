// Run the transpiled ABAP on both sides of a real HTTP connection, and call the
// server once with JSON an ABAP client would never write.
import assert from "node:assert/strict";
import {createServer} from "node:http";
import {once} from "node:events";
import {resolve} from "node:path";
import {pathToFileURL} from "node:url";
await import(pathToFileURL(resolve("out/init.mjs")));
const {Classes, types} = globalThis.abap;
const obj = value => new types.ABAPObject().set(value);
const str = value => new types.String().set(value);

const mock = await new Classes.ZAPI_CL_HU_MOCK().constructor_();
const luw = await new Classes.ZAPI_CL_LUW_MEMORY().constructor_();
const dispatch = await new Classes.ZAPI_CL_DISPATCH().constructor_({io_luw: obj(luw)});
await dispatch.register({iv_object: str("hu"),
  io_handler: obj(await new Classes.ZAPI_CL_HU_HANDLER().constructor_({io_backend: obj(mock)}))});
await dispatch.register({iv_object: str("material"),
  io_handler: obj(await new Classes.ZAPI_CL_MATERIAL_HANDLER().constructor_(
    {io_backend: await Classes.ZAPI_CL_MATERIAL.mock()}))});

const requests = [];
const server = createServer(async (req, res) => {
  try {
    assert.equal(req.method, "POST");
    req.setEncoding("utf8");
    let body = "";
    for await (const chunk of req) body += chunk;
    requests.push(JSON.parse(body));
    const reply = (await dispatch.run({iv_body: str(body)})).get();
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
  const url = "http://127.0.0.1:" + server.address().port + "/api";
  const post = async body => {
    const res = await fetch(url, {method: "POST", body, headers: {"content-type": "application/json"}});
    assert.equal(res.status, 200);
    return res.json();
  };
  const transport = {
    async zapi_if_transport$post({iv_body, ev_body}) {
      ev_body.set(JSON.stringify(await post(iv_body.get())));
    }
  };

  // The ABAP client against the ABAP server.
  const hu = (await Classes.ZAPI_CL_HU.remote({io_transport: obj(transport)})).get();
  const request = new types.Structure({
    vhilm: new types.Character(40), werks: new types.Character(4), lgort: new types.Character(4),
    exidv: new types.Character(20), items: types.TableFactory.construct(new types.Structure({
      matnr: new types.Character(40), quantity: new types.Packed({length: 13, decimals: 3}),
      unit: new types.Character(3), werks: new types.Character(4), lgort: new types.Character(4),
      charg: new types.Character(10)}))});
  request.get().vhilm.set("PAL");
  request.get().werks.set("1000");
  const item = request.get().items.appendInitial();
  item.get().matnr.set('A "B" \\ C');
  item.get().quantity.set(1.125);
  item.get().unit.set("ST");
  const created = (await hu.zapi_if_hu$create({is_request: request})).get().exidv.get().trim();
  assert.ok(created);
  assert.equal(requests.length, 1);
  assert.equal(requests[0].operation, "hu.create");
  assert.equal(requests[0].request_id.length, 32);
  assert.deepEqual(requests[0].data.items, [
    {matnr: 'A "B" \\ C', quantity: "1.125", unit: "ST", werks: "", lgort: "", charg: ""}]);
  assert.equal(mock.contents.array()[0].get().matnr.get().trim(), 'A "B" \\ C');
  assert.equal(mock.contents.array()[0].get().quantity.get(), 1.125);

  // A foreign client: other member order, numbers as numbers, escapes, extra members.
  const foreign = id => post(`{
    "data": {"items": [{"unit": "ST", "quantity": 2, "matnr": "B\\u00fcgel \\ud83d\\udce6", "note": [1, {}]}],
             "werks": "1000", "vhilm": "PAL"},
    "request_id": "${id}", "operation": "hu.create", "version": 1, "trace": null}`);
  const second = await foreign("foreign-1");
  assert.equal(second.status, "ok");
  assert.equal(mock.contents.array()[1].get().matnr.get().trim(), "B\u00fcgel \ud83d\udce6");
  assert.equal(mock.contents.array()[1].get().quantity.get(), 2);

  // The same id again: the recorded answer, and no second handling unit.
  assert.deepEqual(await foreign("foreign-1"), second);
  assert.equal(mock.headers.array().length, 2);
  assert.equal(luw.commits.get(), 2);

  // An invalid item rejects the whole request and leaves the id free.
  const bad = await post(JSON.stringify({version: 1, operation: "hu.create", request_id: "foreign-2",
    data: {vhilm: "PAL", werks: "1000", items: [{matnr: "4711", quantity: 5, unit: "ST"},
      {matnr: "4712", quantity: 0, unit: "ST"}]}}));
  assert.equal(bad.status, "error");
  assert.match(bad.messages[0].text, /Item 2/);
  assert.equal(mock.headers.array().length, 2);
  assert.equal((await foreign("foreign-2")).status, "ok");

  // What a server must refuse.
  for (const [body, text] of [
    [{version: 1, operation: "hu.create", data: {vhilm: "PAL", werks: "1000"}}, /request id/],
    [{version: 1, operation: "hu.delete", request_id: "x", data: {}}, /not available/],
    [{version: 1, operation: "order.create", request_id: "x", data: {}}, /not available/],
    [{version: 1, operation: "hu.create", request_id: "y", data: {vhilm: "PAL", werks: "10000"}}, /too long/],
    [{version: 1, operation: "hu.create", request_id: "y",
      data: {vhilm: "PAL", werks: "1000", items: [{matnr: "1", quantity: "1.1234", unit: "ST"}]}}, /Number expected/],
    [{version: 3, operation: "material.read", data: {matnr: "4711"}}, /version/]]) {
    const answer = await post(JSON.stringify(body));
    assert.equal(answer.status, "error", JSON.stringify(body));
    assert.match(answer.messages[0].text, text);
  }
  assert.equal(mock.headers.array().length, 3);

  // A read needs no id and commits nothing.
  const commits = luw.commits.get();
  const material = await post('{"version":1,"operation":"material.read","data":{"matnr":"4711","werks":"2000"}}');
  assert.deepEqual(material, {status: "ok", data: {matnr: "4711", description: "Hex bolt M8", unit: "ST",
    stocks: [{werks: "2000", quantity: "48.000"}]}});
  assert.equal(luw.commits.get(), commits);

  // An answer that is not one leaves the outcome unknown, with the id to repeat.
  transport.zapi_if_transport$post = async ({ev_body}) => ev_body.set('{"results":[]}');
  await assert.rejects(hu.zapi_if_hu$create({is_request: request}), e => {
    assert.equal(e.constructor.name.toLowerCase(), "zapi_cx_unknown");
    assert.equal(e.request_id.get().length, 32);
    return true;
  });
  console.log("HTTP: ABAP client, foreign JSON, repeated ids, rollback and refusals passed");
} finally {
  server.close();
}
