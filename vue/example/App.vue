<script setup>
import {ref} from "vue"
import {KantiSay, useKanti} from "kanti-tts-vue"

const text = ref("Hello there.")
const shown = ref(true)
const mouth = ref(2)
const {toggle, speaking, error} = useKanti({onLevel: level => mouth.value = 2 + 14 * level})
</script>

<template>
  <label>Text <input v-model="text"></label>
  <KantiSay v-if="shown" class="say" :text="text" label="Speak" />
  <button class="remove" @click="shown = false">Remove</button>
  <p>
    <svg width="120" height="120" viewBox="0 0 120 120">
      <circle cx="60" cy="60" r="56" fill="#ffd166" />
      <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
      <ellipse cx="60" cy="80" rx="16" :ry="mouth" />
    </svg>
    <button @click="toggle('My mouth moves with the sound.')">{{ speaking ? "Stop" : "Talk" }}</button>
    <output>{{ error?.message }}</output>
  </p>
</template>
