"use strict";
const fs = require("node:fs");
const path = require("node:path");
const blockJson = JSON.parse(fs.readFileSync(path.join(__dirname, "../plugin/block/block.json"), "utf8"));
console.log(`WordPress block: ${blockJson.name} (${blockJson.title})`);
