const fs = require("fs");
const P = require("./dist/BnCEK/PartialBuiltin.js");
const src = fs.readFileSync("node_modules/@harmoniclabs/uplc/dist/UPLCTerms/Builtin/UPLCBuiltinTag.js", "utf8");
function ctor(tag) {
  const m = new RegExp('UPLCBuiltinTag\\[UPLCBuiltinTag\\["([^"]+)"\\] = ' + tag + "\\]").exec(src);
  return m[1].split("_").map((p) => (p ? p[0].toUpperCase() + p.slice(1) : "")).join("");
}
const out = ["///|", "pub fn builtin_n_args(tag : BuiltinTag) -> Int {", "  match tag {"];
for (let tag = 0; tag <= 100; tag++) {
  let n;
  try { n = P.PartialBuiltin.getNRequiredArgsFor(tag); } catch (e) { continue; }
  out.push("    " + ctor(tag) + " => " + n);
}
out.push("  }", "}");
fs.writeFileSync("moonbit/uplc/builtin_arity.mbt", out.join("\n") + "\n");
console.log("done");
