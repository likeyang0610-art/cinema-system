<template>
  <div v-loading="loading" class="stat-chart-panel">
    <div class="range-bar">
      <span class="range-label">日期范围：</span>
      <el-date-picker v-model="range" type="daterange" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 300px" @change="load" />
      <el-button size="small" plain @click="clearRange">显示全部</el-button>
    </div>

    <div v-if="isCategoryChart" class="chart-shell">
      <div ref="axisChartRef" class="axis-chart"></div>
      <div ref="scrollRef" class="chart-scroll">
        <div ref="chartRef" class="chart-wide" :style="{ width: chartWidth + 'px' }"></div>
      </div>
    </div>
    <div v-else ref="chartRef" class="chart"></div>
    <div v-if="!loading && !hasData" class="empty-tip">当前筛选范围内暂无统计数据</div>

    <div class="chart-title">{{ title }}</div>
  </div>
</template>

<script setup>
import { ref, computed, nextTick, onMounted, onUnmounted } from 'vue'
import * as echarts from 'echarts'
import { statsApi } from '../api'

const props = defineProps({
  type: { type: String, required: true },
  dimension: { type: String, default: 'time' },
  movieId: { type: Number, default: null }
})
const chartRef = ref()
const axisChartRef = ref()
const scrollRef = ref()
const chartWidth = ref(960)
const loading = ref(false)
const hasData = ref(true)
const isCategoryChart = computed(() => ['box', 'rank', 'occ'].includes(props.type))

function defaultRange() {
  const now = new Date()
  const pad = n => String(n).padStart(2, '0')
  const f = d => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate())
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
  const start = new Date(today); start.setDate(start.getDate() - 7)
  return [f(start), f(today)]
}

const range = ref(defaultRange())
let chart = null
let axisChart = null
let ro = null
let categoryCount = 0

const titles = { box: '票房统计', rank: '影片销量排行', occ: '影片平均上座率', hour: '订单时段分析' }
const title = computed(() => {
  const base = titles[props.type] || ''
  if (props.type === 'hour') return base
  return props.dimension === 'movie' ? `${base}（按日期）` : base
})

const apiMap = {
  box: () => statsApi.boxOffice(range.value ? range.value[0] : null, range.value ? range.value[1] : null, props.dimension, props.movieId),
  rank: () => statsApi.movieRank(range.value ? range.value[0] : null, range.value ? range.value[1] : null, props.dimension, props.movieId),
  occ: () => statsApi.occupancy(range.value ? range.value[0] : null, range.value ? range.value[1] : null, props.movieId),
  hour: () => statsApi.hourly(range.value ? range.value[0] : null, range.value ? range.value[1] : null, props.movieId)
}

function wrap(v) {
  const s = String(v)
  if (s.length <= 7) return s
  const arr = []
  for (let i = 0; i < s.length; i += 7) arr.push(s.slice(i, i + 7))
  return arr.join('\n')
}

// 时段分析固定展示完整 24 小时；后端没有返回的小时用 0 补齐，保留已有数据顺序。
function completeHourlyData(source) {
  const rows = Array.isArray(source) ? source : []
  const byHour = new Map(rows.map(row => [Number(row.hour), row]))
  return Array.from({ length: 24 }, (_, hour) => {
    const row = byHour.get(hour) || {}
    return {
      ...row,
      hour,
      orderCount: Number(row.orderCount ?? row.order_count) || 0,
      amount: Number(row.amount) || 0
    }
  })
}

function formatDateKey(date) {
  const y = date.getFullYear()
  const m = String(date.getMonth() + 1).padStart(2, '0')
  const d = String(date.getDate()).padStart(2, '0')
  return `${y}-${m}-${d}`
}

function completeDateData(source) {
  const rows = Array.isArray(source) ? source : []
  let from
  let to
  if (range.value && range.value.length === 2) {
    from = new Date(`${range.value[0]}T00:00:00`)
    to = new Date(`${range.value[1]}T00:00:00`)
  } else if (rows.length) {
    const dates = rows.map(row => new Date(`${String(row.statDate ?? row.stat_date).slice(0, 10)}T00:00:00`))
      .filter(date => !Number.isNaN(date.getTime()))
      .sort((a, b) => a - b)
    from = dates[0]
    to = dates[dates.length - 1]
  }
  if (!from || !to || Number.isNaN(from.getTime()) || Number.isNaN(to.getTime()) || from > to) return rows

  const byDate = new Map(rows.map(row => [String(row.statDate ?? row.stat_date).slice(0, 10), row]))
  const result = []
  for (const cursor = new Date(from); cursor <= to; cursor.setDate(cursor.getDate() + 1)) {
    const statDate = formatDateKey(cursor)
    const row = byDate.get(statDate) || {}
    result.push({
      ...row,
      statDate,
      boxOffice: Number(row.boxOffice) || 0,
      regularBoxOffice: Number(row.regularBoxOffice) || 0,
      presaleBoxOffice: Number(row.presaleBoxOffice) || 0,
      tickets: Number(row.tickets) || 0,
      regularTickets: Number(row.regularTickets) || 0,
      presaleTickets: Number(row.presaleTickets) || 0,
      occupancyRate: Number(row.occupancyRate) || 0
    })
  }
  return result
}

function fixedAxisMax(values, minimum = 1) {
  const max = Math.max(minimum, ...values.map(value => Number(value) || 0))
  const magnitude = Math.pow(10, Math.max(0, Math.floor(Math.log10(max))))
  const step = magnitude / (max / magnitude >= 5 ? 1 : 2)
  return Math.ceil((max * 1.08) / step) * step
}

function categoryOptions(names, values, color, yName, minimum = 1, percent = false, customSeries = null, legend = null) {
  const maxLines = Math.max(1, ...names.map(name => Math.ceil(String(name).length / 7)))
  const gridBottom = 24 + maxLines * 18
  const yMax = fixedAxisMax(values, minimum)
  const axisLabel = percent ? { formatter: '{value}%' } : {}
  const gridTop = legend ? 62 : 40

  return {
    count: names.length,
    axis: {
      animation: false,
      grid: { left: 70, right: 8, bottom: gridBottom, top: gridTop, containLabel: false },
      xAxis: { type: 'category', data: [''], show: false },
      yAxis: {
        type: 'value', name: yName, min: 0, max: yMax, splitNumber: 4,
        axisLabel, axisLine: { show: true }, axisTick: { show: true }, splitLine: { show: false }
      },
      series: []
    },
    main: {
      animationDuration: 250,
      animationDurationUpdate: 0,
      tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
      ...(legend ? { legend } : {}),
      grid: { left: 8, right: 22, bottom: gridBottom, top: gridTop },
      xAxis: {
        type: 'category', data: names,
        axisLabel: { rotate: 0, interval: 0, formatter: wrap, lineHeight: 18, margin: 12 }
      },
      yAxis: {
        type: 'value', min: 0, max: yMax, splitNumber: 4,
        axisLabel: { show: false }, axisLine: { show: false }, axisTick: { show: false },
        splitLine: { show: true, lineStyle: { color: '#ebeef5' } }
      },
      series: customSeries || [{ type: 'bar', data: values, itemStyle: { color }, barMaxWidth: 40 }]
    }
  }
}

function buildOptions(type, data) {
  if (type === 'box') {
    const totals = data.map(x => Number(x.boxOffice) || 0)
    const series = [
      {
        name: '票房', type: 'bar', data: totals, barMaxWidth: 40,
        itemStyle: { color: '#409eff' }
      }
    ]
    return categoryOptions(
      data.map(x => props.dimension === 'movie' ? x.statDate : x.movieTitle),
      totals, '#409eff', '票房(元)', 1, false, series,
      { top: 4, right: 22, itemWidth: 20, itemHeight: 12, data: ['票房'] }
    )
  }
  if (type === 'rank') {
    const totals = data.map(x => Number(x.tickets) || 0)
    const series = [
      {
        name: '销量', type: 'bar', data: totals, barMaxWidth: 40,
        itemStyle: { color: '#67c23a' }
      }
    ]
    return categoryOptions(
      data.map(x => props.dimension === 'movie' ? x.statDate : x.movieTitle),
      totals, '#67c23a', '销量(张)', 1, false, series,
      { top: 4, right: 22, itemWidth: 20, itemHeight: 12, data: ['销量'] }
    )
  }
  if (type === 'occ') {
    return categoryOptions(
      data.map(x => props.dimension === 'movie' ? x.statDate : x.movieTitle),
      data.map(x => Number(x.occupancyRate) || 0),
      '#e6a23c', '上座率(%)', 10, true
    )
  }
  return {
    main: {
      tooltip: { trigger: 'axis' },
      legend: {},
      grid: { left: 80, right: 90, bottom: 78, top: 50 },
      xAxis: {
        type: 'category', data: data.map(x => x.hour + '时'),
        axisLabel: { interval: 0, rotate: 45, margin: 12 }
      },
      yAxis: [
        { type: 'value', name: '订单数' },
        { type: 'value', name: '金额(元)' }
      ],
      series: [
        { name: '订单数', type: 'bar', yAxisIndex: 0, data: data.map(x => x.orderCount), itemStyle: { color: '#f56c6c' }, barMaxWidth: 30 },
        { name: '金额', type: 'line', yAxisIndex: 1, data: data.map(x => x.amount), smooth: true, itemStyle: { color: '#409eff' } }
      ]
    }
  }
}

function updateChartSize() {
  if (isCategoryChart.value && scrollRef.value) {
    const nextWidth = Math.max(scrollRef.value.clientWidth, categoryCount * 112 + 24)
    if (chartWidth.value !== nextWidth) {
      chartWidth.value = nextWidth
      nextTick(() => { if (chart) chart.resize() })
    } else if (chart) {
      chart.resize()
    }
    if (axisChart) axisChart.resize()
  } else if (chart) {
    chart.resize()
  }
}

async function load() {
  loading.value = true
  try {
    const res = await apiMap[props.type]()
    const rawData = (res.data && res.data.data) || []
    let data = rawData
    if (props.type === 'hour') {
      data = completeHourlyData(rawData)
    } else if (props.dimension === 'movie' && ['box', 'rank', 'occ'].includes(props.type)) {
      data = completeDateData(rawData)
    }
    hasData.value = data.length > 0
    const options = buildOptions(props.type, data)

    if (isCategoryChart.value) {
      categoryCount = options.count
      chartWidth.value = Math.max(scrollRef.value?.clientWidth || 960, categoryCount * 112 + 24)
      await nextTick()
      if (!chart) chart = echarts.init(chartRef.value)
      if (!axisChart) axisChart = echarts.init(axisChartRef.value)
      axisChart.setOption(options.axis, true)
    } else if (!chart) {
      chart = echarts.init(chartRef.value)
    }

    chart.setOption(options.main, true)
    await nextTick()
    updateChartSize()
  } finally {
    loading.value = false
  }
}

function clearRange() { range.value = null; load() }

onMounted(() => {
  load()
  if (typeof ResizeObserver !== 'undefined') {
    ro = new ResizeObserver(updateChartSize)
    const target = scrollRef.value || chartRef.value
    if (target) ro.observe(target)
  }
})

onUnmounted(() => {
  if (ro) ro.disconnect()
  if (axisChart) axisChart.dispose()
  if (chart) chart.dispose()
})
</script>

<style scoped>
.chart-shell { display: flex; width: 100%; min-width: 0; align-items: flex-start; }
.axis-chart { flex: 0 0 88px; width: 88px; height: 480px; background: transparent; position: relative; z-index: 2; }
.chart-scroll {
  flex: 1; min-width: 0; height: 500px; overflow-x: auto; overflow-y: hidden;
  contain: layout paint; overscroll-behavior-x: contain;
  scrollbar-width: thin; scrollbar-color: #8fbff5 #eef1f6;
}
.chart-scroll::-webkit-scrollbar { height: 12px; }
.chart-scroll::-webkit-scrollbar-track { background: #eef1f6; border-radius: 999px; }
.chart-scroll::-webkit-scrollbar-thumb { background: #8fbff5; border-radius: 999px; border: 2px solid #eef1f6; }
.chart-scroll::-webkit-scrollbar-thumb:hover { background: #5a9ee9; }
.chart-wide { height: 480px; }
.chart { height: 500px; }
.chart-title { text-align: center; color: #909399; font-size: 13px; margin-top: 10px; }
.stat-chart-panel { position: relative; min-height: 540px; }
.empty-tip { position: absolute; top: 235px; left: 50%; z-index: 3; transform: translateX(-50%); color: #909399; font-size: 14px; }
.range-bar { display: flex; align-items: center; gap: 10px; margin-bottom: 14px; }
.range-label { color: #606266; font-size: 14px; }
</style>
