<template>
  <div class="audience-panel">
    <div class="audience-toolbar">
      <div><h3>购票受众分析</h3><p>按已支付订单统计年龄与性别构成</p></div>
    </div>
    <div class="chart-grid" v-loading="loading">
      <div>
        <div class="chart-heading">
          <h4>年龄构成</h4>
          <el-button class="unknown-toggle" size="small" plain @click="toggleUnknownAge">
            {{ hideUnknownAge ? '显示未知' : '去除未知' }}
          </el-button>
        </div>
        <div ref="ageEl" class="pie"></div>
      </div>
      <div>
        <div class="chart-heading">
          <h4>性别构成</h4>
          <el-button class="unknown-toggle" size="small" plain @click="toggleUnknownGender">
            {{ hideUnknownGender ? '显示未知' : '去除未知' }}
          </el-button>
        </div>
        <div ref="genderEl" class="pie"></div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import * as echarts from 'echarts'
import { statsApi } from '../api'

const props = defineProps({ movieId: { type: Number, default: null } })
const loading = ref(false)
const ageEl = ref()
const genderEl = ref()
const ageData = ref([])
const genderData = ref([])
const hideUnknownAge = ref(false)
const hideUnknownGender = ref(false)
let ageChart
let genderChart

function option(title, data, colors) {
  return {
    color: colors,
    tooltip: { trigger: 'item', formatter: '{b}<br/>{c} 单（{d}%）' },
    legend: { bottom: 4, left: 'center' },
    series: [{
      name: title, type: 'pie', radius: ['38%', '68%'], center: ['50%', '44%'],
      avoidLabelOverlap: true,
      itemStyle: { borderRadius: 6, borderColor: '#fff', borderWidth: 3 },
      label: { formatter: '{b}\n{d}%' },
      data: data?.length ? data : [{ name: '暂无数据', value: 1, itemStyle: { color: '#e9edf2' } }]
    }]
  }
}

function normalize(data) {
  return (data || []).map(item => ({
    ...item,
    name: !item.name || item.name === '??' ? '未知' : item.name
  }))
}

function renderAge() {
  const data = hideUnknownAge.value
    ? ageData.value.filter(item => item.name !== '未知')
    : ageData.value
  ageChart?.setOption(option('年龄', data, ['#5470c6','#91cc75','#fac858','#ee6666','#73c0de','#9a60b4']), true)
}

function renderGender() {
  const data = hideUnknownGender.value
    ? genderData.value.filter(item => item.name !== '未知')
    : genderData.value
  genderChart?.setOption(option('性别', data, ['#5b8ff9','#f08bb4','#9ca3af']), true)
}

function toggleUnknownAge() {
  hideUnknownAge.value = !hideUnknownAge.value
  renderAge()
}

function toggleUnknownGender() {
  hideUnknownGender.value = !hideUnknownGender.value
  renderGender()
}

async function load() {
  loading.value = true
  try {
    const { data } = await statsApi.audience(props.movieId)
    await nextTick()
    ageChart ||= echarts.init(ageEl.value)
    genderChart ||= echarts.init(genderEl.value)
    ageData.value = normalize(data.data?.age)
    genderData.value = normalize(data.data?.gender)
    renderAge()
    renderGender()
  } finally { loading.value = false }
}
function resize() { ageChart?.resize(); genderChart?.resize() }
onMounted(async () => {
  await load()
  window.addEventListener('resize', resize)
})
watch(() => props.movieId, value => {
  if (value != null) load()
})
onBeforeUnmount(() => { window.removeEventListener('resize', resize); ageChart?.dispose(); genderChart?.dispose() })
</script>

<style scoped>
.audience-panel{background:#fff;border:1px solid #ebeef5;border-radius:12px;padding:20px}.audience-toolbar{display:flex;justify-content:space-between;align-items:center;margin-bottom:12px}.audience-toolbar h3{margin-bottom:5px}.audience-toolbar p{font-size:13px;color:#909399}.chart-grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}.chart-grid>div{border:1px solid #f0f1f3;border-radius:10px;padding:14px}.chart-heading{position:relative;display:flex;align-items:center;justify-content:center;min-height:32px}.chart-heading h4{margin:0;color:#606266}.chart-heading .unknown-toggle{position:absolute;right:2px;border-color:#f56c6c;color:#e84b4b;background:#fff7f7}.chart-heading .unknown-toggle:hover{border-color:#f56c6c;color:#fff;background:#f56c6c}.pie{height:390px}@media(max-width:800px){.chart-grid{grid-template-columns:1fr}.chart-heading{justify-content:space-between}.chart-heading .unknown-toggle{position:static}}
</style>
