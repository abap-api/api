import "./out/init.mjs";

// One run of the demo: the transpiled ABAP client, and in remote mode the transpiled
// ABAP dispatcher behind a transport that needs no network.
export async function run(material, quantity, remote, lose) {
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

  const exchanges = [];
  const transport = {
    async zapi_if_transport$post({iv_body, ev_body, ev_error}) {
      const answer = (await dispatch.run({iv_body})).get();
      const exchange = {request: JSON.parse(iv_body.get()), reply: JSON.parse(answer)};
      if (exchange.request.operation !== "hu.create") return ev_body.set(answer);
      exchanges.push(exchange);
      if (lose && exchanges.length === 1) {
        exchange.lost = true;
        return ev_error.set("Connection closed");
      }
      ev_body.set(answer);
    }
  };
  const materials = (remote ? await Classes.ZAPI_CL_MATERIAL.remote({io_transport: obj(transport)})
    : await Classes.ZAPI_CL_MATERIAL.mock()).get();
  const hu = remote ? (await Classes.ZAPI_CL_HU.remote({io_transport: obj(transport)})).get() : mock;

  const read = new types.Structure({matnr: new types.Character(40), werks: new types.Character(4)});
  read.get().matnr.set(material);
  const found = (await materials.zapi_if_material$read({is_request: read})).get();
  const result = {exchanges, description: found.description.get().trim(), unit: found.unit.get().trim()};

  const request = new types.Structure({
    vhilm: new types.Character(40), werks: new types.Character(4), lgort: new types.Character(4),
    exidv: new types.Character(20), items: types.TableFactory.construct(new types.Structure({
      matnr: new types.Character(40), quantity: new types.Packed({length: 13, decimals: 3}),
      unit: new types.Character(3), werks: new types.Character(4), lgort: new types.Character(4),
      charg: new types.Character(10)}))});
  request.get().vhilm.set("PAL");
  request.get().werks.set("1000");
  const item = request.get().items.appendInitial();
  item.get().matnr.set(material);
  item.get().quantity.set(quantity);
  item.get().unit.set(result.unit);
  const create = async id => {
    const call = {is_request: request};
    if (id) call.iv_request_id = id;
    result.number = (await hu.zapi_if_hu$create(call)).get().exidv.get().trim();
  };
  try {
    await create();
  } catch (e) {
    const name = e.constructor.name.toLowerCase();
    if (name === "zapi_cx_unknown") {
      // The outcome is open. The same request id makes the repetition safe.
      result.unknown = e.request_id.get().trim();
      await create(e.request_id);
    } else if (name === "zapi_cx_error") {
      result.error = (await e.if_message$get_text()).get();
    } else {
      throw e;
    }
  }
  result.stored = mock.headers.array().length;
  result.commits = luw.commits.get();
  result.rollbacks = luw.rollbacks.get();
  return result;
}
