const fs = require("fs");
const B = require("./dist/Machine/BuiltinCosts/BuiltinCosts.js");
const C = require("@harmoniclabs/cardano-costmodels-ts");
const patches = {
  "divideInteger-cpu-arguments-model-arguments-c11": 549,
  "modInteger-cpu-arguments-model-arguments-c11": 549,
  "quotientInteger-cpu-arguments-model-arguments-c11": 549,
  "remainderInteger-cpu-arguments-model-arguments-c11": 549,
  "equalsByteString-cpu-arguments-constant": 24548,
  "equalsByteString-cpu-arguments-intercept": 29498,
  "equalsByteString-cpu-arguments-slope": 38,
  "valueData-cpu-arguments-intercept": 199604,
  "valueData-cpu-arguments-slope": 39211,
  "unValueData-cpu-arguments-c1": 204904,
  "unValueData-memory-arguments-intercept": 11,
  "unValueData-memory-arguments-slope": 1,
};
const costs = { ...C.defaultV4Costs, ...patches };
const map = B.costModelV4ToBuiltinCosts(costs, false, 10);
const names = ["FixedCost","Linear1","Linear2InX","Linear2InY","Linear2InBothAdd","Linear2InBothSub","Linear2InBothMult","Linear2InMin","Linear2InMax","LinearOnEqualXY","LinearInAll3","Linear3InX","Linear3InY","Linear3InZ","Linear3InYAndZ","Linear3InMaxYZ","Quadratic3InZ","Quadratic2InY","ConstYOrLinearZ","ConstMinOrQuadratic2InXY","Quadratic2InMaxMin","Quadratic1","WithInteraction","ExpModCost"];
const fields = {
  FixedCost: ["const"], Linear1: ["quote","slope"], Linear2InX: ["quote","slope"],
  Linear2InY: ["quote","slope"], Linear2InBothAdd: ["quote","slope"],
  Linear2InBothSub: ["quote","slope","min"], Linear2InBothMult: ["quote","slope"],
  Linear2InMin: ["quote","slope"], Linear2InMax: ["quote","slope"],
  LinearOnEqualXY: ["quote","slope","const"], LinearInAll3: ["quote","slope"],
  Linear3InX: ["quote","slope"], Linear3InY: ["quote","slope"], Linear3InZ: ["quote","slope"],
  Linear3InYAndZ: ["quote","slope1","slope2"], Linear3InMaxYZ: ["quote","slope"],
  Quadratic3InZ: ["x0","x1","x2"], Quadratic2InY: ["x0","x1","x2"],
  ConstYOrLinearZ: ["quote","slope"],
  ConstMinOrQuadratic2InXY: ["constant","minimum","c00","c01","c02","c10","c11","c20"],
  Quadratic2InMaxMin: ["minimum","c00","c01","c02","c10","c11","c20"],
  Quadratic1: ["x0","x1","x2"], WithInteraction: ["c00","c10","c01","c11"],
  ExpModCost: ["c00","c11","c12"],
};
function spec(c) {
  const n = c.constructor.name;
  if (!fields[n]) throw new Error("unknown " + n);
  return n + "(" + fields[n].map((f) => c[f].toString() + "N").join(", ") + ")";
}
const src = fs.readFileSync("node_modules/@harmoniclabs/uplc/dist/UPLCTerms/Builtin/UPLCBuiltinTag.js", "utf8");
function ctor(tag) {
  const re = new RegExp('UPLCBuiltinTag\\[UPLCBuiltinTag\\["([^"]+)"\\] = ' + tag + "\\]");
  const m = re.exec(src);
  if (!m) throw new Error("no name for " + tag);
  return m[1].split("_").map((p) => (p ? p[0].toUpperCase() + p.slice(1) : "")).join("");
}
const out = ["///|", "/// Builtin cost specifications generated from the conformance cost model.", "pub enum CostSpec {"];
for (const n of names) {
  out.push("  " + n + "(" + fields[n].map((f) => "BigInt").join(", ") + ")");
}
out.push("}", "", "///|", "pub struct BuiltinCost {", "  cpu : CostSpec", "  mem : CostSpec", "}", "", "///|", "pub fn builtin_costs(tag : BuiltinTag) -> BuiltinCost {", "  match tag {");
for (let tag = 0; tag <= 100; tag++) {
  let x;
  try { x = map(tag); } catch (e) { continue; }
  if (!x) continue;
  out.push("    " + ctor(tag) + " => { cpu: " + spec(x.cpu) + ", mem: " + spec(x.mem) + " }");
}
out.push("    _ => { cpu: FixedCost(0N), mem: FixedCost(0N) }", "  }", "}");
fs.writeFileSync("moonbit/costs/builtin_costs.mbt", out.join("\n") + "\n");
console.log("wrote", out.length, "lines");
