import {run} from "./demo.mjs";
const $ = id => document.getElementById(id);
let remote = true, tab = "abap", response;
const tabs = ["abap", "json", "answer"];

function source() {
  const start = remote ?
    '" Der Transport ist z. B. zapi_cl_destination\nhu = zapi_cl_hu=>remote( transport ).' :
    'hu = zapi_cl_hu=>mock( ).';
  return start + `

" Eine Anfrage: HU anlegen und Material packen
request-vhilm = 'PAL'.
request-werks = '1000'.
item-matnr    = '${$("material").value}'.
item-quantity = ${Number($("qty").value)}.
item-unit     = 'ST'.
APPEND item TO request-items.

TRY.
    created = hu->create( request ).
  CATCH zapi_cx_error INTO error.
    " Abgelehnt: nichts wurde gebucht
  CATCH zapi_cx_unknown INTO unknown.
    " Ausgang offen: dieselbe Kennung wiederholen
    created = hu->create(
      is_request    = request
      iv_request_id = unknown->request_id ).
ENDTRY.`;
}

function render() {
  for (const id of tabs) $(id).setAttribute("aria-pressed", id === tab);
  const el = $("code");
  if (tab === "abap") {
    el.replaceChildren();
    for (const word of source().split(/(".*|'[^']*'|\b(?:TRY|CATCH|ENDTRY|APPEND|INTO|TO)\b|\brequest_id\b)/g)) {
      const span = document.createElement("span");
      span.textContent = word;
      span.className = word.startsWith('"') ? "c" : word.startsWith("'") ? "s" :
        word === "request_id" ? "f" : /^(TRY|CATCH|ENDTRY|APPEND|INTO|TO)$/.test(word) ? "k" : "";
      el.append(span);
    }
  } else if (!response) {
    el.textContent = "Führe zuerst die Anfrage aus.";
  } else if (!remote) {
    el.textContent = JSON.stringify(response.error ? {error: response.error} : {exidv: response.number}, null, 2);
  } else {
    const part = tab === "json" ? "request" : "reply";
    const list = response.exchanges.map(exchange => exchange[part]);
    el.textContent = list.map((data, index) =>
      (list.length > 1 ? "// Versuch " + (index + 1) +
        (part === "reply" && response.exchanges[index].lost ? " · kam nie beim Client an" : "") + "\n" : "") +
      JSON.stringify(data, null, 2)).join("\n\n");
  }
  el.parentElement.scrollTop = 0;
}
function status(cls, title, detail) {
  $("status").className = "status " + cls;
  $("title").textContent = title;
  $("detail").textContent = detail;
}
function reset() {
  response = null;
  tab = "abap";
  $("remote").setAttribute("aria-pressed", remote);
  $("local").setAttribute("aria-pressed", !remote);
  $("explain").textContent = remote ?
    "Der Client sendet die Anfrage als JSON an den Dispatcher. Der bucht sie in einer LUW. Beides läuft hier im Browser." :
    "Dieselbe Anfrage geht ohne JSON direkt an den Mock. Der Aufrufer besitzt die LUW.";
  $("json").hidden = !remote;
  $("loss").hidden = !remote;
  $("fail").textContent = Number($("qty").value) === 0 ? "Menge auf 10" : "Fehler testen";
  status("", "Bereit zum Ausführen", "Die HU entsteht mit ihrem Inhalt in einem Aufruf – ganz oder gar nicht.");
  render();
}
for (const id of tabs) $(id).onclick = () => { tab = id; render(); };
$("remote").onclick = () => { remote = true; reset(); };
$("local").onclick = () => { remote = false; reset(); };
$("material").onchange = $("qty").oninput = $("lose").onchange = reset;
$("fail").onclick = () => { $("qty").value = +$("qty").value === 0 ? 10 : 0; reset(); };
$("copy").onclick = async () => {
  try {
    await navigator.clipboard.writeText($("code").textContent);
    $("copy").textContent = "Kopiert";
  } catch {
    window.getSelection().selectAllChildren($("code"));
    $("copy").textContent = "Markiert";
  }
  setTimeout(() => $("copy").textContent = "Kopieren", 1400);
};
$("form").onsubmit = async event => {
  event.preventDefault();
  $("run").disabled = true;
  try {
    response = await run($("material").value, +$("qty").value, remote, remote && $("lose").checked);
    if (response.error) {
      status("bad", "Abgelehnt · Keine HU gespeichert", response.error.replace(/\.?$/, ".") +
        (remote ? " Der Dispatcher hat die LUW zurückgerollt; die Kennung bleibt frei." : ""));
    } else if (response.unknown) {
      status("ok", "Wiederholt · " + response.number,
        "Die erste Antwort ging verloren. Die Wiederholung mit derselben Kennung bekam die gespeicherte Antwort: " +
        response.stored + " HU, " + response.commits + " Commit.");
    } else {
      status("ok", "Gebucht · " + response.number,
        $("qty").value + " " + response.unit + " " + response.description + " verpackt. " +
        (remote ? "1 Anfrage · 1 LUW." : "Direkter Aufruf."));
    }
    tab = "answer";
    render();
  } catch (e) {
    status("bad", "Demo konnte nicht ausgeführt werden", String(e));
  } finally {
    $("run").disabled = false;
    if (matchMedia("(max-width: 940px)").matches) $("status").scrollIntoView({block: "center"});
  }
};
reset();
$("run").disabled = false;
