<template>
  <div>
    <div class="today-summary" aria-label="今日销售概览">
      <div class="summary-card sales-card">
        <div class="summary-icon">¥</div>
        <div class="summary-content"><span>今日总销售额</span><strong>¥{{ money(today.salesAmount) }}</strong><small>已支付订单累计</small></div>
      </div>
      <div class="summary-card tickets-card">
        <div class="summary-icon">票</div>
        <div class="summary-content"><span>今日总售出票数</span><strong>{{ formatNumber(today.ticketCount) }} 张</strong><small>有效票数合计</small></div>
      </div>
      <div class="summary-card champion-card">
        <div class="summary-icon">冠</div>
        <div class="summary-content"><span>今日票房冠军</span><strong class="champion-title" :title="today.championTitle">{{ today.championTitle || '暂无数据' }}</strong><small>{{ today.championTitle && today.championTitle !== '暂无数据' ? `票房 ¥${money(today.championAmount)}` : '等待今日销售数据' }}</small></div>
      </div>
    </div>
    <div class="stat-tabs dimension-tabs" aria-label="统计维度">
      <button type="button" class="stat-tab" :class="{ active: dimension === 'time' }" @click="changeDimension('time')">按时间</button>
      <button type="button" class="stat-tab" :class="{ active: dimension === 'movie' }" @click="changeDimension('movie')">按影片</button>
    </div>
    <div v-if="dimension === 'movie'" class="movie-filter">
      <span>选择影片：</span>
      <el-select v-model="movieId" filterable placeholder="请选择要分析的影片" style="width:260px">
        <el-option v-for="movie in movies" :key="movie.id" :label="movie.title" :value="movie.id" />
      </el-select>
    </div>
    <div class="stat-tabs">
      <button v-for="t in tabs" :key="t.value" type="button" class="stat-tab" :class="{ active: sub === t.value }" @click="sub = t.value">{{ t.label }}</button>
    </div>
    <el-alert v-if="dimension === 'movie' && !movieId" title="请先选择一部影片，再查看该影片在不同时段的统计效果" type="info" show-icon :closable="false" />
    <template v-else>
      <div v-if="sub === 'box'"><StatChart :key="chartKey('box')" type="box" :dimension="dimension" :movie-id="movieId" /></div>
      <div v-if="sub === 'rank'"><StatChart :key="chartKey('rank')" type="rank" :dimension="dimension" :movie-id="movieId" /></div>
      <div v-if="sub === 'occ'"><StatChart :key="chartKey('occ')" type="occ" :dimension="dimension" :movie-id="movieId" /></div>
      <div v-if="sub === 'hour'"><StatChart :key="chartKey('hour')" type="hour" :dimension="dimension" :movie-id="movieId" /></div>
      <div v-if="sub === 'audience'"><AudienceCharts :key="chartKey('audience')" :movie-id="movieId" /></div>
      <div v-if="sub === 'heat'"><HeatChart :key="chartKey('heat')" :dimension="dimension" :movie-id="movieId" /></div>
    </template>
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { adminApi, statsApi } from '../api'
import StatChart from './StatChart.vue'
import AudienceCharts from './AudienceCharts.vue'
import HeatChart from './HeatChart.vue'

const sub = ref('box')
const dimension = ref('time')
const movieId = ref(null)
const movies = ref([])
const today = ref({ salesAmount: 0, ticketCount: 0, championTitle: '暂无数据', championAmount: 0 })
const allTabs = [
  { value: 'box', label: '票房统计' },
  { value: 'rank', label: '影片销量排行' },
  { value: 'occ', label: '影片平均上座率' },
  { value: 'hour', label: '订单时段分析' },
  { value: 'audience', label: '受众人群分析' },
  { value: 'heat', label: '影片热度统计' }
]
const tabs = computed(() => allTabs.filter(item => dimension.value === 'movie' || item.value !== 'audience'))
const chartKey = type => `${dimension.value}-${movieId.value || 'all'}-${type}`
const money = value => Number(value || 0).toFixed(2)
const formatNumber = value => Number(value || 0).toLocaleString('zh-CN')
function changeDimension(value) {
  dimension.value = value
  if (value === 'time') {
    // 按时间统计不绑定具体影片，清除上一次按影片选择的 ID。
    movieId.value = null
  } else if (!movieId.value && movies.value.length) {
    movieId.value = movies.value[0].id
  }
}

onMounted(async () => {
  const [{ data }, { data: summaryRes }] = await Promise.all([
    adminApi.movieOptions(),
    statsApi.todaySummary()
  ])
  today.value = { ...today.value, ...(summaryRes.data || {}) }
  const dateKey = new Date().toLocaleDateString('en-CA')
  movies.value = (data.data || [])
    .filter(movie => movie.releaseDate && movie.releaseDate <= dateKey && Number(movie.status) === 1 && (!movie.offlineDate || movie.offlineDate >= dateKey))
    // 默认影片优先选择较早上映的影片，避免刚上映且尚无订单的影片导致按影片图表全空。
    .sort((a, b) => String(a.releaseDate).localeCompare(String(b.releaseDate)) || Number(a.id) - Number(b.id))
  if (dimension.value === 'movie' && !movieId.value && movies.value.length) movieId.value = movies.value[0].id
})

watch(dimension, () => {
  if (!tabs.value.some(item => item.value === sub.value)) sub.value = tabs.value[0].value
})
</script>

<style scoped>
.dimension-tabs { margin-top: 4px; margin-bottom: 10px; }
.today-summary { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; margin: 4px 0 22px; }
.summary-card { position: relative; display: flex; align-items: center; gap: 14px; min-height: 106px; padding: 18px 20px; overflow: hidden; border: 1px solid #ebeef5; border-radius: 14px; background: #fff; box-shadow: 0 5px 18px rgba(31,35,41,.06); }
.summary-card::after { position: absolute; right: -28px; bottom: -42px; width: 120px; height: 120px; border-radius: 50%; background: rgba(255,255,255,.2); content: ''; }
.sales-card { background: linear-gradient(135deg, #fff5f3, #fff); border-color: #ffe0dc; }.tickets-card { background: linear-gradient(135deg, #f1f8ff, #fff); border-color: #dceeff; }.champion-card { background: linear-gradient(135deg, #fff9ed, #fff); border-color: #f9e5b8; }
.summary-icon { z-index: 1; display: grid; flex: 0 0 46px; width: 46px; height: 46px; place-items: center; border-radius: 13px; color: #fff; font-size: 21px; font-weight: 700; }.sales-card .summary-icon { background: linear-gradient(135deg,#ff8075,#f03d3d); }.tickets-card .summary-icon { background: linear-gradient(135deg,#62b1ff,#409eff); }.champion-card .summary-icon { background: linear-gradient(135deg,#f4c65d,#e6a23c); }
.summary-content { z-index: 1; display: flex; min-width: 0; flex-direction: column; gap: 4px; }.summary-content span { color: #909399; font-size: 13px; }.summary-content strong { color: #303133; font-size: 23px; line-height: 1.15; }.sales-card strong { color: #f03d3d; }.summary-content small { color: #b1b5bd; font-size: 12px; }.champion-title { max-width: 210px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.movie-filter { display: flex; align-items: center; gap: 8px; margin: 2px 0 14px; color: #606266; font-size: 14px; }
.stat-tabs { display: flex; flex-wrap: wrap; gap: 10px; margin: 12px 0 18px; }
.stat-tab {
  border: 1px solid #e4e7ed; background: #fff; color: #606266;
  padding: 9px 22px; border-radius: 999px; cursor: pointer;
  font-size: 14px; line-height: 1; transition: all .2s; outline: none;
}
.stat-tab:hover { color: #f03d3d; border-color: #f03d3d; transform: translateY(-1px); }
.stat-tab.active {
  background: linear-gradient(135deg, #ff5a5a, #e83030); color: #fff;
  border-color: transparent; font-weight: 600;
  box-shadow: 0 6px 16px rgba(240,61,61,.35);
}
@media (max-width: 760px) { .today-summary { grid-template-columns: 1fr; gap: 10px; } }
</style>
