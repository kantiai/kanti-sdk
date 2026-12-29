import path from "node:path";
import { Clipboard, environment, showHUD } from "@raycast/api";
import { KantiRaycastEngine } from "./kanti.js";

export default async function Command() {
  try {
    const text = await Clipboard.readText();
    if (!text || !text.trim()) {
      await showHUD("Clipboard is empty.");
      return;
    }
    const engine = new KantiRaycastEngine(path.join(environment.assetsPath, "kanti.wasm"));
    await showHUD("Speaking clipboard with Kanti Tiny...");
    await engine.speak(text);
  } catch (err) {
    await showHUD(`Kanti Tiny: ${err.message}`);
  }
}
