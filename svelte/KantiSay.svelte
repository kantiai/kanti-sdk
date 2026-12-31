<script>
  import {createKanti} from "./kanti.svelte.js"
  let {text, seed, label = "Listen", stopLabel = "Stop", children, onend, onerror, onlevel, ...rest} = $props()
  const kanti = createKanti({onLevel: level => onlevel?.(level)})

  async function click() {
    const line = typeof text === "function" ? text() : text
    if (await kanti.toggle(line, seed)) onend?.()
    else if (kanti.error) (onerror ?? console.error)(kanti.error)
  }
</script>

<button type="button" data-speaking={kanti.speaking || undefined} {...rest} onclick={click}>
  {#if children}{@render children(kanti.speaking)}{:else}{kanti.speaking ? stopLabel : label}{/if}
</button>
