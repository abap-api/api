// Classic CALL FUNCTION does not get the same signature checks as method calls.
// Use the ABAP syntax tree and resolved variables, including DDIC components.
import {Config, Expressions as E, Statements as S, Nodes, Registry, MemoryFile, SyntaxLogic} from "@abaplint/core";
import {readFileSync, readdirSync} from "node:fs";
import {join} from "node:path";
import {strict as assert} from "node:assert";
const spec = JSON.parse(readFileSync(new URL("./contract.json", import.meta.url)));

function checkOperand(arg, expected, table, at, scope) {
  const expression = arg.getChildren().at(-1).concatTokens();
  if (expected === "ABAP_BOOL" && expression === "'X'") return;
  const [name, ...path] = expression.split("-");
  let type = scope.findVariable(name)?.getType();
  for (const component of path) type = type?.getComponentByName?.(component.toUpperCase());
  if (table) type = type?.getRowType?.();
  assert(type, at+" cannot resolve "+expression);
  const kind = type.constructor.name;
  if (expected === "CLIKE" && ["CharacterType","StringType"].includes(kind)) return;
  if (kind === "CharacterType" && type.getLength() === spec.elements[expected]) return;
  const actual = type.getDDICName?.() ?? type.getQualifiedName() ?? kind;
  assert.equal(actual.toUpperCase(), expected, at+" expected "+expected+", got "+actual);
}

function validateCall(stmt, at, scope) {
  const literal = stmt.findFirstExpression(E.FunctionName).concatTokens();
  const name = literal.slice(1,-1).toUpperCase();
  const fm = spec.functions[name];
  assert(/^'[A-Z0-9_/]+'$/i.test(literal) && fm, at+" unreviewed function "+literal);
  assert(!stmt.findFirstExpression(E.Destination), at+" unreviewed remote function");
  const seen = new Set();
  let section;
  for (const part of stmt.findFirstExpression(E.FunctionParameters)?.getChildren() ?? []) {
    if (part instanceof Nodes.TokenNode) {
      section = part.concatTokens().toUpperCase();
      continue;
    }
    if (section === "EXCEPTIONS") {
      for (const mapping of part.getChildren()) {
        assert(/^(ERROR_MESSAGE|OTHERS)\s*=\s*\d+$/i.test(mapping.concatTokens()), at+" unreviewed exception mapping");
      }
      continue;
    }
    assert(fm[section], at+" "+name+" unexpected "+section);
    for (const arg of part.getChildren()) {
      const p = arg.findFirstExpression(E.ParameterName)?.concatTokens().toUpperCase();
      assert(p && fm[section][p] && !seen.has(p), at+" "+name+" invalid "+section+" "+p);
      seen.add(p);
      checkOperand(arg, fm[section][p], section === "TABLES", at+" "+name+" "+p, scope);
    }
  }
  for (const p of fm.require ?? []) assert(seen.has(p), at+" "+name+" missing "+p);
}

function validateSelect(stmt, at) {
  const tables = stmt.findAllExpressions(E.DatabaseTable).map(t=>t.concatTokens().toUpperCase());
  // A table this repository ships is checked by the syntax check against its own definition.
  const own = tables.length === 1 && registry.getObject("TABL", tables[0]);
  if (own && !registry.isDependency(own)) return;
  assert(tables.length === 1 && spec.tables[tables[0]], at+" unreviewed SQL source "+tables);
  const fields = stmt.findAllExpressions(E.SQLFieldName);
  assert(fields.length, at+" no static SQL fields");
  for (const field of fields) {
    const key = field.concatTokens().toUpperCase();
    assert(spec.tables[tables[0]][key], at+" unknown SQL field "+tables[0]+"-"+key);
  }
}

function files(dir) {
  return readdirSync(dir,{recursive:true}).filter(x=>/\.(abap|xml)$/.test(x)).map(x=>{
    const path = join(dir,x);
    return new MemoryFile(path,readFileSync(path,"utf8"));
  });
}
const registry = new Registry(new Config(readFileSync("abaplint.json","utf8")));
registry.addFiles(files("src"));
registry.addDependencies(files("deps/src"));
registry.parse();
let calls=0, selects=0;
for (const obj of registry.getObjects()) {
  if (registry.isDependency(obj)) continue;
  let syntax;
  for (const file of obj.getABAPFiles?.() ?? []) {
    const path = file.getFilename();
    for (const stmt of file.getStatements()) {
      const at = path+":"+stmt.getFirstToken().getRow();
      if (stmt.get() instanceof S.CallFunction) {
        syntax ??= new SyntaxLogic(registry,obj).run();
        validateCall(stmt,at,syntax.spaghetti.lookupPosition(stmt.getFirstToken().getStart(),path));
        calls++;
      } else if (stmt.get() instanceof S.Select || stmt.get() instanceof S.SelectLoop) {
        validateSelect(stmt,at);
        selects++;
      }
    }
  }
}
assert(calls && selects,"Expected SAP function and SQL checks to run");
console.log("SAP 702: checked "+calls+" function calls and "+selects+" SELECT statements");
