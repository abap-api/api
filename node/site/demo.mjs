import "./out/init.mjs";

// A destination-free transport. Both endpoints execute the transpiled ABAP.
export async function run(material, quantity, remote) {
  const {Classes, types} = globalThis.abap;
  const backend = await new Classes.ZAPI_CL_MOCK_BATCH().constructor_();
  const obj = value => new types.ABAPObject().set(value);
  let request, reply;
  const transport = {
    async zapi_if_transport$post({iv_body, ev_body}) {
      request = JSON.parse(iv_body.get());
      const response = await Classes.ZAPI_CL_DISPATCH.dispatch({iv_body, io_executor: obj(backend)});
      reply = JSON.parse(response.get());
      ev_body.set(response);
    }
  };
  const api = (remote
    ? await Classes.ZAPI_CL_BUSINESS.remote({io_transport:obj(transport)})
    : await Classes.ZAPI_CL_BUSINESS.mock()).get();
  const mm = (await api.zapi_if_business$mm_mat()).get();
  const sd = (await api.zapi_if_business$sd_hu()).get();
  await api.zapi_if_business$begin();
  const mat = (await mm.zapi_if_mm_mat$read({iv_matnr:material})).get();
  const hu = (await sd.zapi_if_sd_hu$create({iv_vhilm:"PAL",iv_werks:"1000"})).get();
  await sd.zapi_if_sd_hu$pack_material({
    io_exidv:await hu.ref_exidv(), io_matnr:await mat.ref_matnr(), iv_quantity:quantity, iv_unit:"ST"
  });
  const result = (await api.zapi_if_business$commit()).get();
  return {request,reply, error:result.message.get(), number:hu.exidv.get().trim(),
    description:mat.description.get().trim(), stocks:mat.stocks.array().map(row=>row.get().quantity.get()),
    stored:remote ? backend.sd_hu.get().headers.array().length : undefined};
}
