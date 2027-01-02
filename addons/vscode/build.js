#!/usr/bin/env node
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { execFileSync } = require("node:child_process");

const extDir = __dirname;
const repoRoot = path.resolve(extDir, "..");
const pkg = JSON.parse(fs.readFileSync(path.join(extDir, "package.json"), "utf8"));

const srcWasm = require("../core/wasm/find.js");

fs.mkdirSync(path.join(extDir, "wasm"), { recursive: true });
fs.mkdirSync(path.join(extDir, "assets"), { recursive: true });
fs.mkdirSync(path.join(extDir, "dist"), { recursive: true });

const outWasm = path.join(extDir, "wasm", "kanti.wasm");
if (srcWasm !== outWasm) {
  fs.copyFileSync(srcWasm, outWasm);
  fs.copyFileSync(require("../core/wasm/find-simd.js"), path.join(extDir, "wasm", "kanti-simd.wasm"));
}
fs.copyFileSync(path.join(repoRoot, "assets/icons/icon-128.png"), path.join(extDir, "assets", "icon.png"));
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(extDir, legal));
}

// Microsoft's own packer. A hand-made archive was refused by the Marketplace (TF400898): LICENSE has no file type there.
const vsixPath = path.join(extDir, "dist", `${pkg.name}-${pkg.version}.vsix`);
fs.rmSync(vsixPath, { force: true });
execFileSync("npx", ["--yes", "@vscode/vsce@4.1.1", "package", "--no-dependencies", "-o", vsixPath], {
  cwd: extDir,
  stdio: "inherit",
});

const stat = fs.statSync(vsixPath);
console.log(`Built ${path.relative(repoRoot, vsixPath)} (${stat.size} bytes)`);
