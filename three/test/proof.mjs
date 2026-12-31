// First: npm install && npm run build in ../example
import {fileURLToPath} from "node:url"
import {listen} from "../../vanilla/test/harness.mjs"
await listen(fileURLToPath(new URL("../example/dist", import.meta.url)), {args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"], ignore: /GL Driver Message/})
