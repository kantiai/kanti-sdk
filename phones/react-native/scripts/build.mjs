#!/usr/bin/env node
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const pkgDir = path.resolve(__dirname, "..");
const tsc = process.env.TSC_BIN || "tsc";

fs.rmSync(path.join(pkgDir, "dist"), { recursive: true, force: true });

const common = [
  "--target", "ES2020",
  "--strict",
  "--skipLibCheck",
  "--moduleResolution", "node",
  "--esModuleInterop",
  path.join(pkgDir, "src/index.ts"),
  path.join(pkgDir, "src/nativeRuntime.ts"),
  path.join(pkgDir, "src/NativeKantiTts.ts"),
  path.join(pkgDir, "types/ambient.d.ts"),
];

execFileSync(tsc, [...common, "--module", "CommonJS", "--outDir", path.join(pkgDir, "dist/cjs")], { stdio: "inherit" });
execFileSync(tsc, [...common, "--module", "ES2020", "--outDir", path.join(pkgDir, "dist/esm")], { stdio: "inherit" });
execFileSync(tsc, [...common, "--module", "ES2020", "--declaration", "--emitDeclarationOnly", "--outDir", path.join(pkgDir, "dist/types")], { stdio: "inherit" });

// Rewrite extensionless relative imports in dist/esm/*.js to include .js for strict ESM compatibility.
for (const file of fs.readdirSync(path.join(pkgDir, "dist/esm"))) {
  if (!file.endsWith(".js")) continue;
  const full = path.join(pkgDir, "dist/esm", file);
  const src = fs.readFileSync(full, "utf8");
  const patched = src.replace(/(from\s+["'])(\.\/[^"']+)(["'])/g, (_, a, rel, c) =>
    rel.endsWith(".js") ? `${a}${rel}${c}` : `${a}${rel}.js${c}`
  );
  fs.writeFileSync(full, patched);
}

fs.writeFileSync(path.join(pkgDir, "dist/cjs/package.json"), JSON.stringify({ type: "commonjs" }, null, 2) + "\n");
fs.writeFileSync(path.join(pkgDir, "dist/esm/package.json"), JSON.stringify({ type: "module" }, null, 2) + "\n");
console.log("Built react-native dist/{cjs,esm,types}");
