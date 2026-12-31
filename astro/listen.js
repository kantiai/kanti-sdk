import {createVoice, textOf} from "kanti-tts-player"

if (!customElements.get("kanti-listen")) customElements.define("kanti-listen", class extends HTMLElement {
  connectedCallback() {
    const button = this.querySelector("button")
    const [idle, busy] = button.children
    this.voice ??= createVoice({
      onSpeaking: speaking => {
        idle.hidden = speaking
        busy.hidden = !speaking
        button.toggleAttribute("data-speaking", speaking)
      },
      onLevel: detail => this.dispatchEvent(new CustomEvent("kanti-level", {detail, bubbles: true}))
    })
    button.onclick = () => this.play()
  }

  // Also runs when Astro swaps the page in a view transition.
  disconnectedCallback() { this.voice.stop() }

  async play() {
    const {text, read, seed} = this.dataset
    const page = read ? document.querySelector(read) : this.closest("article") ?? document.querySelector("article, main") ?? document.body
    try {
      if (!text && !page) throw new Error(`KantiSay found nothing at "${read}".`)
      if (await this.voice.toggle(text ?? textOf(page), seed ? Number(seed) : undefined))
        this.dispatchEvent(new CustomEvent("kanti-end", {bubbles: true}))
    } catch (error) {
      console.error(error)
      this.dispatchEvent(new CustomEvent("kanti-error", {detail: error, bubbles: true}))
    }
  }
})
