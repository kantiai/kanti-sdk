<script>
  import {KantiSay, createKanti} from "kanti-tts-svelte"
  let text = $state("Hello there.")
  let shown = $state(true)
  let mouth = $state(2)
  const face = createKanti({onLevel: level => mouth = 2 + 14 * level})
</script>

<label>Text <input bind:value={text}></label>
{#if shown}<KantiSay class="say" {text} label="Speak" />{/if}
<button class="remove" onclick={() => shown = false}>Remove</button>
<p>
  <svg width="120" height="120" viewBox="0 0 120 120">
    <circle cx="60" cy="60" r="56" fill="#ffd166" />
    <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
    <ellipse cx="60" cy="80" rx="16" ry={mouth} />
  </svg>
  <button onclick={() => face.toggle("My mouth moves with the sound.")}>{face.speaking ? "Stop" : "Talk"}</button>
  <output>{face.error?.message}</output>
</p>
