"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { KantiWorkerClient } = require("../src/engine");

async function main() {
  const client = new KantiWorkerClient();
  try {
    const wav = await client.sayWav("Build finished in 12 seconds with zero errors.");
    const outPath = path.join(__dirname, "build-ready.wav");
    fs.writeFileSync(outPath, wav);
    console.log(`Wrote ${outPath} (${wav.length} bytes, ${client.sampleRate} Hz)`);
  } finally {
    await client.dispose();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
