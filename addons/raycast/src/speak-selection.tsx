import path from "node:path";
import { environment, getSelectedText, showHUD } from "@raycast/api";
import { KantiRaycastEngine } from "./kanti.js";

export default async function Command() {
  try {
    const text = await getSelectedText();
    if (!text || !text.trim()) {
      await showHUD("Select text first.");
      return;
    }
    const engine = new KantiRaycastEngine(path.join(environment.assetsPath, "kanti.wasm"));
    await showHUD("Speaking with Kanti Tiny...");
    await engine.speak(text);
  } catch (err) {
    await showHUD(`Kanti Tiny: ${err.message}`);
  }
}
