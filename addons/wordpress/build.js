#!/usr/bin/env node
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { execFileSync } = require("node:child_process");

const dir = __dirname;
const repoRoot = path.resolve(dir, "..");
const pluginDir = path.join(dir, "plugin");

fs.mkdirSync(path.join(pluginDir, "wasm"), { recursive: true });
fs.mkdirSync(path.join(dir, "wp-assets"), { recursive: true });
fs.mkdirSync(path.join(dir, "dist"), { recursive: true });

fs.copyFileSync(require("../core/wasm/find.js"), path.join(pluginDir, "wasm/kanti.wasm"));
fs.copyFileSync(require("../core/wasm/find-simd.js"), path.join(pluginDir, "wasm/kanti-simd.wasm"));
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(pluginDir, legal));
}
// WordPress.org SVN assets/ icons
fs.copyFileSync(path.join(repoRoot, "assets/icons/icon-128.png"), path.join(dir, "wp-assets/icon-128x128.png"));
fs.copyFileSync(path.join(repoRoot, "assets/icons/icon-256.png"), path.join(dir, "wp-assets/icon-256x256.png"));
fs.copyFileSync(path.join(repoRoot, "assets/mark.svg"), path.join(dir, "wp-assets/icon.svg"));

const stage = path.join(dir, "build/kanti-listen-block");
fs.rmSync(path.join(dir, "build"), { recursive: true, force: true });
fs.cpSync(pluginDir, stage, { recursive: true });

const zipPath = path.join(dir, "dist/kanti-listen-block-1.1.0.zip");
fs.rmSync(zipPath, { force: true });
execFileSync("zip", ["-rq", zipPath, "kanti-listen-block"], { cwd: path.join(dir, "build"), stdio: "inherit" });
console.log(`Built ${path.relative(repoRoot, zipPath)} (${fs.statSync(zipPath).size} bytes)`);
