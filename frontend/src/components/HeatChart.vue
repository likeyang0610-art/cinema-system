<template>
  <div v-loading="loading" class="heat-panel">
    <div class="heat-toolbar">
      <span class="range-label">日期范围：</span>
      <el-date-picker v-model="range" type="daterange" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 300px" @change="load" />
      <el-button size="small" plain @click="resetRange">恢复完整范围</el-button>
    </div>
    <div ref="scrollRef" class="heat-scroll">
      <div ref="chartRef" class="heat-chart" :style="{ width: chartWidth + 'px' }"></div>
    </div>
    <div v-if="!loading && !rows.length" class="empty-tip">当前范围内暂无热度数据</div>
    <div class="chart-caption">{{ dimension === 'movie' ? '所选影片每日热度变化' : '所选日期范围结束日的各影片热度' }}</div>
  </div>
</template>

<script setup>
import { nextTick, onMounted, onUnmounted, ref, watch } from 'vue'
import * as echarts from 'echarts'
import { statsApi } from '../api'

const props = defineProps({
  dimension: { type: String, default: 'time' },
  movieId: { type: Number, default: null }
})

const FULL_RANGE = ['2026-08-11', '2026-09-22']
const range = ref([...FULL_RANGE])
const rows = ref([])
const loading = ref(false)
const chartRef = ref()
const scrollRef = ref()
const chartWidth = ref(960)
let chart = null
let ro = null

function dateKey(value) { return String(value || '').slice(0, 10) }
function score(row) { return Number(row.heatScore ?? row.heat_score) || 0 }
function wrapTitle(value) {
  const text = String(value || '')
  if (text.length <= 7) return text
  const lines = []
  for (let i = 0; i < text.length; i += 7) lines.push(text.slice(i, i + 7))
  return lines.join('\n')
}
function resetRange() { range.value = [...FULL_RANGE]; load() }

function buildOption() {
  if (props.dimension === 'movie') {
    const data = [...rows.value].sort((a, b) => dateKey(a.heatDate ?? a.heat_date).localeCompare(dateKey(b.heatDate ?? b.heat_date)))
    chartWidth.value = Math.max(scrollRef.value?.clientWidth || 960, 960)
    return {
      animationDuration: 220,
      tooltip: { trigger: 'axis', formatter: params => { const item = params[0]; const row = data[item.dataIndex]; return `${item.axisValue}<br/>热度：${item.value}<br/>等级：${row.heatLabel ?? row.heat_label ?? ''}` } },
      grid: { left: 58, right: 28, top: 30, bottom: 54 },
      xAxis: { type: 'category', data: data.map(row => dateKey(row.heatDate ?? row.heat_date)), boundaryGap: false, axisLabel: { interval: 2, rotate: 35 } },
      yAxis: { type: 'value', min: 0, max: 100, name: '热度', splitNumber: 5 },
      series: [{ name: '热度', type: 'line', smooth: true, data: data.map(score), symbol: 'circle', symbolSize: 6, lineStyle: { width: 3, color: '#f56c6c' }, itemStyle: { color: '#f56c6c' }, areaStyle: { color: 'rgba(245,108,108,.14)' } }]
    }
  }

  // 按时间：在选定日期范围内，为每部影片取“最新一天”的热度值，
  // 不把多天热度求平均，横轴始终是影片名称。
  const grouped = new Map()
  rows.value.forEach(row => {
    const movieId = row.movieId ?? row.movie_id
    if (movieId == null) return
    const date = dateKey(row.heatDate ?? row.heat_date)
    const old = grouped.get(String(movieId))
    if (!old || date > old.date) {
      grouped.set(String(movieId), {
        date,
        title: row.movieTitle ?? row.movie_title ?? `影片 ${movieId}`,
        value: score(row),
        label: row.heatLabel ?? row.heat_label ?? ''
      })
    }
  })
  const data = [...grouped.values()].sort((a, b) => b.value - a.value || a.title.localeCompare(b.title, 'zh-CN'))
  const names = data.map(item => item.title)
  const values = data.map(item => item.value)
  chartWidth.value = Math.max(scrollRef.value?.clientWidth || 960, names.length * 112 + 24)
  return {
    animationDuration: 220,
    tooltip: {
      trigger: 'axis',
      axisPointer: { type: 'shadow' },
      formatter: params => {
        const item = params[0]
        const row = data[item.dataIndex]
        return `${row.title}<br/>热度：${row.value}<br/>等级：${row.label}<br/>统计日期：${row.date}`
      }
    },
    grid: { left: 58, right: 28, top: 30, bottom: 72 },
    xAxis: { type: 'category', data: names, axisLabel: { interval: 0, rotate: 0, formatter: wrapTitle, lineHeight: 18, margin: 12 } },
    yAxis: { type: 'value', min: 0, max: 100, name: '热度', splitNumber: 5 },
    series: [{ name: '热度', type: 'bar', data: values, barMaxWidth: 40, itemStyle: { color: '#409eff' } }]
  }
}

function render() {
  if (!chartRef.value) return
  chart ||= echarts.init(chartRef.value)
  chart.setOption(buildOption(), true)
  // 先按实际内容宽度调整 ECharts 画布，避免 162 个影片被压缩到可视区域内。
  chart.resize({ width: chartWidth.value })
}

function resizeChart() {
  if (chart) chart.resize({ width: chartWidth.value })
}

async function load() {
  if (props.dimension === 'movie' && !props.movieId) {
    rows.value = []
    await nextTick(render)
    return
  }
  loading.value = true
  try {
    const { data } = await statsApi.heat(range.value?.[0], range.value?.[1], props.dimension === 'movie' ? props.movieId : null)
    rows.value = Array.isArray(data.data) ? data.data : []
    await nextTick(render)
  } finally {
    loading.value = false
  }
}

watch(() => [props.dimension, props.movieId], load)
onMounted(load)
onMounted(() => {
  if (typeof ResizeObserver !== 'undefined') {
    ro = new ResizeObserver(resizeChart)
    if (scrollRef.value) ro.observe(scrollRef.value)
  }
})
onUnmounted(() => {
  if (ro) ro.disconnect()
  chart?.dispose()
})
</script>

<style scoped>
.heat-panel { min-height: 430px; padding: 4px 0 12px; }
.heat-toolbar { display: flex; align-items: center; gap: 8px; margin-bottom: 10px; color: #606266; font-size: 14px; }
.heat-scroll { width: 100%; overflow-x: auto; overflow-y: hidden; scrollbar-width: thin; scrollbar-color: #8fbff5 #eef1f6; }
.heat-scroll::-webkit-scrollbar { height: 10px; }
.heat-scroll::-webkit-scrollbar-track { background: #eef1f6; border-radius: 999px; }
.heat-scroll::-webkit-scrollbar-thumb { background: #8fbff5; border-radius: 999px; border: 2px solid #eef1f6; }
.heat-chart { height: 390px; }
.chart-caption { margin-top: -4px; color: #909399; text-align: center; font-size: 13px; }
.empty-tip { padding: 100px 0; color: #909399; text-align: center; }
@media (max-width: 700px) { .heat-toolbar { flex-wrap: wrap; } .heat-toolbar :deep(.el-date-editor) { width: 250px !important; } }
</style>
