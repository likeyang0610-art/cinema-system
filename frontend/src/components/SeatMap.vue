<template>
  <div class="seat-map">
    <div class="screen">银 幕</div>
    <div v-for="row in rows" :key="row" class="seat-row">
      <span class="row-label">{{ row }}排</span>
      <div v-for="col in cols" :key="col" class="seat-cell">
        <div v-if="getSeat(row, col)"
             class="seat"
             :class="{ sold: isSold(row, col), selected: isSelected(row, col), couple: getSeat(row, col).seatType === '情侣座' }"
             @click="toggle(row, col)">
          {{ getSeat(row, col).seatType === '情侣座' ? '❤' : '' }}
        </div>
        <div v-else class="seat empty"></div>
      </div>
      <span class="row-label">{{ row }}排</span>
    </div>
    <div class="legend">
      <span><i class="dot free"></i>可选</span>
      <span><i class="dot sel"></i>已选</span>
      <span><i class="dot sold"></i>已售</span>
      <span><i class="heart">❤</i> 情侣座</span>
    </div>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'

const props = defineProps({
  seats: { type: Array, default: () => [] },
  soldSeatIds: { type: Array, default: () => [] }
})
const emit = defineEmits(['update:selected'])

const selected = ref([])
const seatMap = computed(() => {
  const m = {}
  props.seats.forEach(s => { m[s.rowNo + '-' + s.colNo] = s })
  return m
})
const rows = computed(() => props.seats.reduce((mx, s) => Math.max(mx, s.rowNo), 0))
const cols = computed(() => props.seats.reduce((mx, s) => Math.max(mx, s.colNo), 0))

function getSeat(r, c) { return seatMap.value[r + '-' + c] }
function isSold(r, c) { const s = getSeat(r, c); return s && props.soldSeatIds.includes(s.id) }
function isSelected(r, c) { const s = getSeat(r, c); return s && selected.value.includes(s.id) }
function toggle(r, c) {
  const s = getSeat(r, c)
  if (!s || isSold(r, c)) return
  const i = selected.value.indexOf(s.id)
  if (i >= 0) selected.value.splice(i, 1)
  else selected.value.push(s.id)
  emit('update:selected', [...selected.value])
}
</script>

<style scoped>
.seat-map { text-align: center; }
.screen {
  width: 70%; margin: 0 auto 20px; padding: 10px; border-radius: 6px;
  background: #e5e9f2; color: #666; font-size: 15px; letter-spacing: 8px;
}
.seat-row { display: flex; align-items: center; justify-content: center; margin-bottom: 8px; }
.row-label { width: 44px; font-size: 12px; color: #999; }
.seat-cell { width: 34px; height: 34px; margin: 2px; }
.seat {
  width: 30px; height: 30px; border-radius: 6px 6px 10px 10px;
  background: #cfe3ff; border: 1px solid #79a9f5; cursor: pointer;
  display: flex; align-items: center; justify-content: center;
  font-size: 10px; color: #e64340; transition: all .15s;
}
.seat:hover { transform: scale(1.1); }
.seat.sold { background: #e4e7ed; border-color: #c0c4cc; cursor: not-allowed; }
.seat.selected { background: #f56c6c; border-color: #f56c6c; }
.seat.couple { background: #f3d19e; border-color: #e6a23c; }
.seat.empty { visibility: hidden; }
.legend { margin-top: 14px; display: flex; justify-content: center; gap: 20px; color: #666; font-size: 13px; }
.dot { display: inline-block; width: 14px; height: 14px; border-radius: 3px; margin-right: 4px; vertical-align: -2px; }
.dot.free { background: #cfe3ff; border: 1px solid #79a9f5; }
.dot.sel { background: #f56c6c; }
.dot.sold { background: #e4e7ed; border: 1px solid #c0c4cc; }
.legend .heart { color: #e64340; font-style: normal; }
</style>