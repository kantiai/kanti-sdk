// First: npm install && npm run build in ../example
import {fileURLToPath} from "node:url"
import {listen} from "./harness.mjs"
await listen(fileURLToPath(new URL("../example/dist", import.meta.url)))
