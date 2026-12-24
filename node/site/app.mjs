import {run} from "./demo.mjs";
const $ = id => document.getElementById(id);
let remote = true, tab = "abap", response;
const tabs = ["abap","json","answer"];

function source() {
  const start = remote ?
    'CREATE OBJECT transport.\napi = zapi_cl_business=>remote( transport ).' :
    'api = zapi_cl_business=>mock( ).';
  return start + `
api->begin( ).

" 1 · Material lesen
mat = api->mm_mat( )->read( iv_matnr = '${$("material").value}' ).

" 2 · HU anlegen
hu = api->sd_hu( )->create(
  iv_vhilm = 'PAL' iv_werks = '1000' ).

" 3 · Beide Ergebnisse verwenden
api->sd_hu( )->pack_material(
  io_matnr    = mat->ref_matnr( )
  io_exidv    = hu->ref_exidv( )
  iv_quantity = ${Number($("qty").value)}
  iv_unit     = 'ST' ).

result = api->commit( ).`;
}

function render() {
  for (const id of tabs) $(id).setAttribute("aria-pressed",id === tab);
  const el = $("code");
  if (tab === "abap") {
    el.replaceChildren();
    for (const word of source().split(/(".*|'[^']*'|\b(?:CREATE OBJECT|begin|commit)\b|\bref_\w+)/g)) {
      const span = document.createElement("span");
      span.textContent = word;
      span.className = word.startsWith('"') ? "c" : word.startsWith("'") ? "s" :
        word.startsWith("ref_") ? "f" : /^(begin|commit|CREATE OBJECT)$/.test(word) ? "k" : "";
      el.append(span);
    }
  } else if (!response) {
    el.textContent = "Führe zuerst den Commit aus.";
  } else {
    const data = tab === "json" ? response.request : response.reply ??
      (response.error ? {error:response.error} : {exidv:response.number,material:response.description});
    el.textContent = JSON.stringify(data,null,2);
  }
  el.parentElement.scrollTop = 0;
}
function status(cls,title,detail) {
  $("status").className = "status "+cls;
  $("title").textContent = title;
  $("detail").textContent = detail;
}
function reset() {
  response = null;
  tab = "abap";
  $("remote").setAttribute("aria-pressed",remote);
  $("local").setAttribute("aria-pressed",!remote);
  $("explain").textContent = remote ?
    "Der Client sendet alle drei Schritte als ein JSON-Paket an den Dispatcher. Beides läuft hier im Browser." :
    "Die Session ruft den Mock direkt auf. Dieselben drei Schritte laufen ohne JSON im Browser.";
  $("json").hidden = !remote;
  $("fail").textContent = Number($("qty").value) === 0 ? "Menge auf 10" : "Fehler testen";
  status("", "Bereit zum Ausführen", "Die HU-Nummer und die Materialnummer werden beim Commit aufgelöst.");
  render();
}
for (const id of tabs) $(id).onclick = () => { tab = id; render(); };
$("remote").onclick = () => {remote = true; reset();};
$("local").onclick = () => {remote = false; reset();};
$("material").onchange = $("qty").oninput = reset;
$("fail").onclick = () => { $("qty").value = +$("qty").value === 0 ? 10 : 0; reset(); };
$("copy").onclick = async () => {
  try {
    await navigator.clipboard.writeText($("code").textContent);
    $("copy").textContent = "Kopiert";
  } catch {
    window.getSelection().selectAllChildren($("code"));
    $("copy").textContent = "Markiert";
  }
  setTimeout(()=> $("copy").textContent = "Kopieren",1400);
};
$("form").onsubmit = async event => {
  event.preventDefault();
  $("commit").disabled = true;
  try {
    response = await run($("material").value,+$("qty").value,remote);
    const packet = remote ? "1 JSON-Paket" : "Direkter Aufruf";
    if (response.error) {
      status("bad","Rollback · Keine HU gespeichert", "Die Menge muss größer als 0 sein. Auch das Anlegen der HU wurde zurückgenommen.");
    } else {
      status("ok","Commit erfolgreich · "+response.number,
        $("qty").value+" Stück von Material "+$("material").value+" verpackt. 3 Aufrufe · "+packet+".");
    }
    tab = "answer";
    render();
  } catch (e) {
    status("bad","Demo konnte nicht ausgeführt werden",String(e));
  } finally {
    $("commit").disabled = false;
    if (matchMedia("(max-width: 940px)").matches) $("status").scrollIntoView({block:"center"});
  }
};
reset();
$("commit").disabled = false;
