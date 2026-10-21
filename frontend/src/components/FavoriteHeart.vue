<template>
  <svg class="favorite-heart-icon" viewBox="0 0 24 24" aria-hidden="true" :class="{ filled }">
    <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78L12 21.23l8.84-8.84a5.5 5.5 0 0 0 0-7.78Z" />
  </svg>
</template>

<script setup>
defineProps({ filled: Boolean })
</script>

<style scoped>
.favorite-heart-icon{display:block;flex:0 0 auto;width:1.35em;height:1.35em;fill:transparent;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round;transition:color .18s ease,fill .18s ease,transform .18s ease}
.favorite-heart-icon.filled{fill:currentColor}
</style>
