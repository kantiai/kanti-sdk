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
if (srcWasm !== outWasm) fs.copyFileSync(srcWasm, outWasm);
fs.copyFileSync(path.join(repoRoot, "assets/icons/icon-128.png"), path.join(extDir, "assets", "icon.png"));
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(extDir, legal));
}

// Package a valid OPC VSIX archive (compatible with VS Code, Cursor, Windsurf, Open VSX)
const stageDir = path.join(extDir, "build", "vsix-stage");
fs.rmSync(stageDir, { recursive: true, force: true });
const extStage = path.join(stageDir, "extension");
fs.mkdirSync(extStage, { recursive: true });

const copyRel = (rel) => {
  const from = path.join(extDir, rel);
  const to = path.join(extStage, rel);
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
};

for (const file of [
  "package.json",
  "README.md",
  "CHANGELOG.md",
  "LICENSE",
  "NOTICE",
  "CMUDICT-LICENSE",
  "assets/icon.png",
  "wasm/kanti.wasm",
  "src/extension.js",
  "src/engine.js",
  "src/worker.js",
  "src/audio.js",
  "src/format.js",
]) {
  copyRel(file);
}

const contentTypes = `<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension=".json" ContentType="application/json"/>
  <Default Extension=".js" ContentType="application/javascript"/>
  <Default Extension=".wasm" ContentType="application/wasm"/>
  <Default Extension=".md" ContentType="text/markdown"/>
  <Default Extension=".png" ContentType="image/png"/>
  <Default Extension=".vsixmanifest" ContentType="text/xml"/>
  <Default Extension="" ContentType="text/plain"/>
</Types>
`;

const xmlEsc = (s) =>
  String(s)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");

const manifest = `<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="${xmlEsc(pkg.name)}" Version="${xmlEsc(pkg.version)}" Publisher="${xmlEsc(pkg.publisher)}"/>
    <DisplayName>${xmlEsc(pkg.displayName)}</DisplayName>
    <Description xml:space="preserve">${xmlEsc(pkg.description)}</Description>
    <Tags>${xmlEsc(pkg.keywords.join(","))}</Tags>
    <Categories>${xmlEsc(pkg.categories.join(","))}</Categories>
    <GalleryFlags>Public</GalleryFlags>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value="${xmlEsc(pkg.engines.vscode)}"/>
      <Property Id="Microsoft.VisualStudio.Code.ExtensionDependencies" Value=""/>
      <Property Id="Microsoft.VisualStudio.Code.ExtensionPack" Value=""/>
      <Property Id="Microsoft.VisualStudio.Code.ExtensionKind" Value="ui,workspace"/>
      <Property Id="Microsoft.VisualStudio.Services.Links.Source" Value="${xmlEsc(pkg.repository.url)}"/>
      <Property Id="Microsoft.VisualStudio.Services.Links.Support" Value="${xmlEsc(pkg.bugs.url)}"/>
      <Property Id="Microsoft.VisualStudio.Services.Links.Learn" Value="${xmlEsc(pkg.homepage)}"/>
    </Properties>
    <License>extension/LICENSE</License>
    <Icon>extension/assets/icon.png</Icon>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code"/>
  </Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.Details" Path="extension/README.md" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.Changelog" Path="extension/CHANGELOG.md" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.License" Path="extension/LICENSE" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Icons.Default" Path="extension/assets/icon.png" Addressable="true"/>
  </Assets>
</PackageManifest>
`;

fs.writeFileSync(path.join(stageDir, "[Content_Types].xml"), contentTypes, "utf8");
fs.writeFileSync(path.join(stageDir, "extension.vsixmanifest"), manifest, "utf8");

const vsixPath = path.join(extDir, "dist", `${pkg.name}-${pkg.version}.vsix`);
fs.rmSync(vsixPath, { force: true });
execFileSync("zip", ["-rq", vsixPath, "[Content_Types].xml", "extension.vsixmanifest", "extension"], {
  cwd: stageDir,
  stdio: "inherit",
});

const stat = fs.statSync(vsixPath);
console.log(`Built ${path.relative(repoRoot, vsixPath)} (${stat.size} bytes)`);
