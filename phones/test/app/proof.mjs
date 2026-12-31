// Writes proof.ts (or proof.js) with the 50 reference sentences and their expected results.
import { readFileSync, writeFileSync } from "node:fs";
const read = (name) => readFileSync(new URL(`../${name}`, import.meta.url), "utf8").trimEnd().split("\n");
writeFileSync(process.argv[2], `export const sentences = ${JSON.stringify(read("sentences.txt"))};\nexport const expected = ${JSON.stringify(read("expected.txt"))};\n`);
