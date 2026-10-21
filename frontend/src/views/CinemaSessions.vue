<template>
  <div v-if="movie && cinema" class="sessions-page">
    <nav class="breadcrumb" aria-label="面包屑导航">
      <button type="button" @click="router.push('/')">首页</button><span>/</span>
      <button type="button" @click="router.push('/movie/' + movie.id)">{{ movie.title }}</button><span>/</span>
      <button type="button" @click="backToCinemas">选择影院</button><span>/</span><strong>选择场次</strong>
    </nav>

    <section class="cinema-banner">
      <img :src="posterUrl" :alt="movie.title" />
      <div class="cinema-copy">
        <span class="step-label">已选择影院</span>
        <h1>{{ cinema.name }}</h1>
        <p>{{ cinema.address }}</p>
        <div class="cinema-meta"><span>{{ movie.title }}</span><span>{{ movie.duration }} 分钟</span><span>下架至 {{ movie.offlineDate || '待定' }}</span><span v-if="cinema.phone">影院电话：{{ cinema.phone }}</span></div>
      </div>
      <button type="button" class="change-cinema" @click="backToCinemas">更换影院</button>
    </section>

    <section class="date-panel">
      <h2>选择日期</h2>
      <div class="date-tabs">
        <button v-for="date in dateOptions" :key="date.value" type="button" :class="{ active: selectedDate === date.value, disabled: date.disabled }" :disabled="date.disabled" @click="selectedDate = date.value">
          <b>{{ date.week }}</b><span>{{ date.label }}</span>
        </button>
      </div>
    </section>

    <section class="session-panel">
      <div class="session-heading"><h2>选择场次</h2><p>{{ selectedDateLabel }} · 共 {{ filteredSessions.length }} 场</p></div>
      <div v-if="filteredSessions.length" class="session-table">
        <div class="session-table__head"><span>放映时间</span><span>影片信息</span><span>放映厅</span><span>售价</span><span>选座购票</span></div>
        <div v-for="session in filteredSessions" :key="session.id" class="session-row">
          <div class="time-cell"><b>{{ timeOf(session.showTime) }}</b><span>{{ endTime(session.showTime) }} 散场</span></div>
          <div class="version-cell"><b>{{ session.hallType || '普通' }}</b><span>{{ movie.genre }}</span></div>
          <div class="hall-cell"><b>{{ session.hallName }}</b><span>{{ session.capacity }} 座</span></div>
          <div class="price-cell"><em>￥</em><b>{{ session.price }}</b></div>
          <button type="button" class="seat-button" @click="router.push('/booking/' + session.id)">选座购票</button>
        </div>
      </div>
      <el-empty v-else description="该日期暂无可售场次，请选择其他日期" :image-size="90" />
    </section>
  </div>
</template>

<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { movieApi } from '../api'

const route = useRoute()
const router = useRouter()
const movie = ref(null)
const cinema = ref(null)
const sessions = ref([])
const selectedDate = ref('')
const nowTimestamp = ref(Date.now())
let clockTimer
const city = computed(() => route.query.city || '济南')
const weekNames = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']
const posterUrl = computed(() => movie.value?.posterUrl || `/posters/m${movie.value?.id}.svg`)
const visibleSessions = computed(() => sessions.value.filter(item => isFutureSession(item)))
const dateOptions = computed(() => buildDateOptions(nowTimestamp.value))
const filteredSessions = computed(() => visibleSessions.value.filter(item => (item.showTime || '').slice(0, 10) === selectedDate.value).sort((a, b) => String(a.showTime).localeCompare(String(b.showTime))))
const selectedDateLabel = computed(() => {
  const current = dateOptions.value.find(item => item.value === selectedDate.value)
  return current ? `${current.week} ${current.label}` : '暂无日期'
})

onMounted(async () => {
  clockTimer = window.setInterval(updateClock, 30000)
  try {
    const movieId = route.params.movieId
    const cinemaId = Number(route.params.cinemaId)
    const [movieResult, cinemaResult, sessionResult] = await Promise.all([
      movieApi.detail(movieId),
      movieApi.cinemas(movieId, city.value),
      movieApi.sessions(movieId, cinemaId)
    ])
    movie.value = movieResult.data.data
    sessions.value = sessionResult.data.data || []
    cinema.value = (cinemaResult.data.data || []).find(item => Number(item.id) === cinemaId) || cinemaFromSession(sessions.value[0], cinemaId)
    const requestedDate = String(route.query.date || '')
    const requested = dateOptions.value.find(item => item.value === requestedDate && !item.disabled)
    selectedDate.value = requested?.value || dateOptions.value.find(item => !item.disabled)?.value || ''
    if (!cinema.value) throw new Error('未找到影院信息')
  } catch (error) {
    ElMessage.error(error.response?.data?.message || error.message || '加载影院场次失败')
  }
})

onBeforeUnmount(() => window.clearInterval(clockTimer))

function cinemaFromSession(session, id) {
  if (!session) return null
  return { id, name: session.cinemaName, address: session.cinemaAddress, city: session.cinemaCity }
}

function backToCinemas() {
  router.push({ path: `/movie/${route.params.movieId}/cinemas`, query: { city: city.value } })
}

function timeOf(showTime) { return (showTime || '').slice(11, 16) }
function isFutureSession(session) {
  const showTimestamp = new Date(session.showTime).getTime()
  return Number.isFinite(showTimestamp) && showTimestamp > nowTimestamp.value
}
function localDateKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}
function buildDateOptions(timestamp) {
  const now = new Date(timestamp)
  return Array.from({ length: 14 }, (_, index) => {
    const date = new Date(now.getFullYear(), now.getMonth(), now.getDate() + index)
    return {
      value: localDateKey(date),
      week: index === 0 ? '今天' : index === 1 ? '明天' : weekNames[date.getDay()],
      label: `${date.getMonth() + 1}月${date.getDate()}日`,
      disabled: Boolean(movie.value?.offlineDate && localDateKey(date) > movie.value.offlineDate)
    }
  })
}
function updateClock() {
  const previousToday = localDateKey(new Date(nowTimestamp.value))
  nowTimestamp.value = Date.now()
  if (!selectedDate.value || selectedDate.value === previousToday) {
    selectedDate.value = localDateKey(new Date(nowTimestamp.value))
  }
}
function endTime(showTime) {
  if (!showTime || !movie.value?.duration) return '--:--'
  const date = new Date(showTime)
  date.setMinutes(date.getMinutes() + movie.value.duration)
  return `${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`
}
</script>

<style scoped>
.sessions-page { max-width: 1120px; margin: 0 auto 32px; color: #333; }
.breadcrumb { display: flex; height: 44px; align-items: center; gap: 8px; color: #888; font-size: 13px; }
.breadcrumb button { padding: 0; border: 0; background: transparent; color: #666; font: inherit; cursor: pointer; }
.breadcrumb button:hover { color: #ef4238; }.breadcrumb strong { color: #333; font-weight: 400; }
.cinema-banner { display: flex; min-height: 180px; padding: 24px 30px; align-items: center; gap: 24px; background: linear-gradient(110deg, #30264e, #493668); color: #fff; }
.cinema-banner img { width: 92px; height: 130px; object-fit: cover; box-shadow: 0 8px 22px rgba(0,0,0,.35); }
.cinema-copy { min-width: 0; flex: 1; }.step-label { color: #ffca66; font-size: 13px; }.cinema-copy h1 { margin: 7px 0 10px; font-size: 27px; font-weight: 500; }.cinema-copy > p { color: #ddd6e6; font-size: 14px; }
.cinema-meta { display: flex; margin-top: 18px; gap: 10px; flex-wrap: wrap; }.cinema-meta span { padding: 5px 10px; border: 1px solid rgba(255,255,255,.24); border-radius: 2px; color: #eee9f3; font-size: 12px; }
.change-cinema { padding: 9px 18px; border: 1px solid rgba(255,255,255,.6); border-radius: 2px; background: transparent; color: #fff; font: inherit; cursor: pointer; }.change-cinema:hover { background: rgba(255,255,255,.12); }
.date-panel, .session-panel { margin-top: 18px; background: #fff; border: 1px solid #eee; }.date-panel { display: flex; min-height: 104px; padding: 18px 24px; align-items: center; gap: 28px; }.date-panel h2, .session-heading h2 { font-size: 18px; font-weight: 500; white-space: nowrap; }
.date-tabs { display: flex; gap: 8px; overflow-x: auto; }.date-tabs button { display: flex; min-width: 82px; padding: 8px 10px; border: 1px solid #ddd; border-radius: 2px; background: #fff; flex-direction: column; align-items: center; gap: 4px; color: #555; font: inherit; cursor: pointer; }.date-tabs button b { font-size: 14px; }.date-tabs button span { font-size: 12px; }.date-tabs button.active { border-color: #ef4238; background: #ef4238; color: #fff; }
.date-tabs button.disabled { border-color: #eee; background: #f6f6f6; color: #bbb; cursor: not-allowed; }
.session-heading { display: flex; min-height: 62px; padding: 0 24px; border-bottom: 1px solid #eee; align-items: center; justify-content: space-between; }.session-heading p { color: #999; font-size: 13px; }
.session-table__head, .session-row { display: grid; grid-template-columns: 1.05fr 1fr 1.35fr .8fr 100px; align-items: center; column-gap: 20px; }.session-table__head { min-height: 44px; padding: 0 24px; background: #fafafa; color: #888; font-size: 12px; }.session-row { min-height: 92px; margin: 0 24px; border-bottom: 1px solid #eee; }.session-row:last-child { border-bottom: 0; }
.time-cell, .version-cell, .hall-cell { display: flex; flex-direction: column; gap: 7px; }.time-cell b { font-size: 21px; font-weight: 500; }.time-cell span, .version-cell span, .hall-cell span { color: #999; font-size: 12px; }.version-cell b, .hall-cell b { color: #555; font-size: 14px; font-weight: 500; }
.price-cell { color: #ef4238; }.price-cell em { font-style: normal; font-size: 13px; }.price-cell b { font-size: 22px; font-weight: 500; }
.seat-button { padding: 9px 13px; border: 1px solid #ef4238; border-radius: 2px; background: #ef4238; color: #fff; font: inherit; font-size: 13px; cursor: pointer; }.seat-button:hover { background: #d9362d; }
@media (max-width: 720px) { .sessions-page { margin: 0 -10px 24px; }.breadcrumb { padding: 0 12px; overflow: hidden; white-space: nowrap; }.cinema-banner { padding: 18px; align-items: flex-start; }.cinema-banner img { width: 72px; height: 102px; }.cinema-copy h1 { font-size: 21px; }.change-cinema { display: none; }.date-panel { padding: 14px; flex-direction: column; align-items: flex-start; gap: 12px; }.date-tabs { width: 100%; }.session-heading { padding: 0 14px; }.session-table__head { display: none; }.session-row { grid-template-columns: 72px 1fr 72px; margin: 0 14px; padding: 14px 0; gap: 10px; }.version-cell { display: none; }.hall-cell { min-width: 0; }.seat-button { grid-column: 3; }.price-cell { grid-column: 3; grid-row: 1; text-align: center; } }
</style>
