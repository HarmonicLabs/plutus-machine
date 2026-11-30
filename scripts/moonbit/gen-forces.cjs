const fs = require("fs");
const U = require("./node_modules/@harmoniclabs/uplc/dist/UPLCTerms/Builtin/UPLCBuiltinTag.js");
const src = fs.readFileSync("node_modules/@harmoniclabs/uplc/dist/UPLCTerms/Builtin/UPLCBuiltinTag.js", "utf8");
function ctor(tag) {
  const m = new RegExp('UPLCBuiltinTag\\[UPLCBuiltinTag\\["([^"]+)"\\] = ' + tag + "\\]").exec(src);
  return m[1].split("_").map((p) => (p ? p[0].toUpperCase() + p.slice(1) : "")).join("");
}
const out = ["///|", "pub fn builtin_tag_n_required_forces(tag : BuiltinTag) -> Int {", "  match tag {"];
for (let tag = 0; tag <= 100; tag++) {
  const n = U.getNRequiredForces(tag);
  out.push("    " + ctor(tag) + " => " + n);
}
out.push("  }", "}");
const p = "moonbit/uplc/builtin_tag.mbt";
let b = fs.readFileSync(p, "utf8");
const start = b.indexOf("///|\npub fn builtin_tag_n_required_forces");
if (start >= 0) b = b.slice(0, start);
fs.writeFileSync(p, b.trimEnd() + "\n\n" + out.join("\n") + "\n");
console.log("done");
