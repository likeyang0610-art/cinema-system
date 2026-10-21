<template>
  <div v-if="movie" class="cinema-page">
    <nav class="breadcrumb" aria-label="面包屑导航">
      <button type="button" @click="router.push('/')">首页</button><span>/</span>
      <button type="button" @click="router.push('/movie/' + movie.id)">电影</button><span>/</span><strong>影院</strong>
    </nav>

    <section class="movie-context">
      <img :src="posterUrl" :alt="movie.title" />
      <div class="movie-context__body"><span>正在选座购票</span><h1>{{ movie.title }}</h1><p>{{ movie.genre }} · {{ movie.duration }} 分钟 · 下架至 {{ movie.offlineDate || '待定' }}</p></div>
      <button type="button" class="detail-link" @click="router.push('/movie/' + movie.id)">查看影片详情</button>
    </section>

    <section class="filters" aria-label="影院筛选">
      <div class="filter-row city-row"><span class="filter-label">当前城市:</span><el-select v-model="city" class="city-select" @change="loadCinemas"><el-option v-for="item in cities" :key="item" :label="item" :value="item" /></el-select><span class="location-note">默认定位济南，可切换城市</span></div>
      <div class="filter-row"><span class="filter-label">观影日期:</span><button v-for="date in dateOptions" :key="date.value" type="button" class="filter-chip" :class="{ active: selectedDate === date.value, disabled: date.disabled }" :disabled="date.disabled" @click="selectedDate = date.value">{{ date.label }}</button></div>
      <div class="filter-row"><span class="filter-label">品牌:</span><button type="button" class="filter-chip" :class="{ active: brand === '' }" @click="brand = ''">全部</button><button v-for="item in brandOptions" :key="item" type="button" class="filter-chip" :class="{ active: brand === item }" @click="brand = item">{{ item }}</button></div>
      <div class="filter-row"><span class="filter-label">行政区:</span><button type="button" class="filter-chip" :class="{ active: district === '' }" @click="district = ''">全部</button><button v-for="item in districtOptions" :key="item" type="button" class="filter-chip" :class="{ active: district === item }" @click="district = item">{{ item }}</button></div>
      <div class="filter-row"><span class="filter-label">影厅类型:</span><button type="button" class="filter-chip" :class="{ active: hallType === '' }" @click="hallType = ''">全部</button><button v-for="item in hallTypeOptions" :key="item" type="button" class="filter-chip" :class="{ active: hallType === item }" @click="hallType = item">{{ item }}厅</button></div>
    </section>

    <section class="cinema-results">
      <div class="results-heading"><h2>影院列表 <span>筛选</span></h2><p>共 {{ filteredCinemas.length }} 家符合条件的影院</p></div>
      <div v-if="filteredCinemas.length" class="cinema-list">
        <article v-for="cinema in filteredCinemas" :key="cinema.id" class="cinema-item">
          <div class="cinema-info"><button type="button" class="cinema-name" @click="goCinema(cinema)">{{ cinema.name }}</button><p>地址：{{ cinema.address }}</p><div class="tags"><span v-if="cinema.brand" class="cinema-tag">{{ cinema.brand }}</span><span v-for="type in cinemaHallTypes(cinema.id)" :key="type" class="cinema-tag cinema-tag--muted">{{ type }}厅</span></div></div>
          <div class="cinema-price"><div><em>￥</em><b>{{ cinemaMinPrice(cinema.id) }}</b><span>起</span></div><small>{{ cinemaSessionCount(cinema.id) }} 场可选</small></div>
          <button type="button" class="seat-button" @click="goCinema(cinema)">查看场次</button>
        </article>
      </div>
      <el-empty v-else description="暂无符合筛选条件的影院，请调整筛选条件" :image-size="90" />
    </section>

  </div>
</template>

<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { cinemaApi, movieApi } from '../api'

const route = useRoute()
const router = useRouter()
const movie = ref(null)
const city = ref('济南')
const cities = ref(['济南'])
const cinemas = ref([])
const allSessions = ref([])
const selectedDate = ref('')
const brand = ref('')
const district = ref('')
const hallType = ref('')
const nowTimestamp = ref(Date.now())
let clockTimer
const weekNames = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']

const posterUrl = computed(() => movie.value?.posterUrl || `/posters/m${movie.value?.id}.svg`)
const citySessions = computed(() => allSessions.value.filter(item => item.cinemaCity === city.value && isFutureSession(item)))
const brandOptions = computed(() => [...new Set(cinemas.value.map(item => item.brand).filter(Boolean))])
const districtOptions = computed(() => [...new Set(cinemas.value.map(item => item.district).filter(Boolean))])
const hallTypeOptions = computed(() => [...new Set(citySessions.value.map(item => item.hallType).filter(Boolean))])
const dateOptions = computed(() => buildDateOptions(nowTimestamp.value))
const filteredCinemas = computed(() => cinemas.value.filter(cinema => {
  if (brand.value && cinema.brand !== brand.value) return false
  if (district.value && cinema.district !== district.value) return false
  return cinemaVisibleSessions(cinema.id).length > 0
}))

onMounted(async () => {
  clockTimer = window.setInterval(updateClock, 30000)
  try {
    const [movieResult, cityResult] = await Promise.all([movieApi.detail(route.params.id), cinemaApi.cities()])
    movie.value = movieResult.data.data
    cities.value = cityResult.data.data?.length ? cityResult.data.data : ['济南']
    if (!cities.value.includes(city.value)) city.value = cities.value[0]
    await loadCinemas()
  } catch (error) { ElMessage.error(error.response?.data?.message || '加载影院信息失败') }
})

onBeforeUnmount(() => window.clearInterval(clockTimer))

async function loadCinemas() {
  try {
    brand.value = ''
    district.value = ''
    hallType.value = ''
    const [cinemaResult, sessionResult] = await Promise.all([movieApi.cinemas(route.params.id, city.value), movieApi.sessions(route.params.id)])
    cinemas.value = cinemaResult.data.data || []
    allSessions.value = sessionResult.data.data || []
    selectedDate.value = localDateKey(new Date(nowTimestamp.value))
  } catch (error) { ElMessage.error(error.response?.data?.message || '加载城市影院失败') }
}

function goCinema(cinema) {
  router.push({
    path: `/movie/${movie.value.id}/cinema/${cinema.id}/sessions`,
    query: { city: city.value, date: selectedDate.value }
  })
}

function cinemaVisibleSessions(cinemaId) {
  return citySessions.value.filter(item =>
    item.cinemaId === cinemaId
    && (!selectedDate.value || (item.showTime || '').slice(0, 10) === selectedDate.value)
    && (!hallType.value || item.hallType === hallType.value)
  )
}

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
    const dayName = index === 0 ? '今天' : index === 1 ? '明天' : weekNames[date.getDay()]
    const value = localDateKey(date)
    return { value, label: `${dayName} ${date.getMonth() + 1}月${date.getDate()}日`, disabled: Boolean(movie.value?.offlineDate && value > movie.value.offlineDate) }
  })
}

function updateClock() {
  const previousToday = localDateKey(new Date(nowTimestamp.value))
  nowTimestamp.value = Date.now()
  if (!selectedDate.value || selectedDate.value === previousToday) {
    selectedDate.value = localDateKey(new Date(nowTimestamp.value))
  }
}

function cinemaHallTypes(cinemaId) { return [...new Set(cinemaVisibleSessions(cinemaId).map(item => item.hallType).filter(Boolean))] }
function cinemaSessionCount(cinemaId) { return cinemaVisibleSessions(cinemaId).length }
function cinemaMinPrice(cinemaId) {
  const prices = cinemaVisibleSessions(cinemaId).map(item => Number(item.price)).filter(Number.isFinite)
  return prices.length ? Math.min(...prices).toFixed(2).replace(/\.00$/, '') : '--'
}
</script>

<style scoped>
.cinema-page { max-width: 1200px; margin: 0 auto 32px; color: #333; }
.breadcrumb { display: flex; align-items: center; gap: 9px; height: 42px; color: #777; font-size: 14px; }.breadcrumb button { padding: 0; border: 0; color: #666; background: transparent; font: inherit; cursor: pointer; }.breadcrumb button:hover { color: #ef4238; }.breadcrumb strong { color: #333; font-weight: 400; }
.movie-context { display: flex; align-items: center; gap: 16px; min-height: 116px; padding: 14px 24px; background: #fff; border: 1px solid #eee; }.movie-context img { width: 58px; height: 82px; border-radius: 2px; object-fit: cover; box-shadow: 0 3px 8px rgba(0,0,0,.18); }.movie-context__body { min-width: 0; flex: 1; }.movie-context__body > span { color: #ef4238; font-size: 13px; }.movie-context h1 { margin: 4px 0 7px; color: #222; font-size: 22px; font-weight: 500; }.movie-context p { color: #777; font-size: 14px; }
.detail-link, .seat-button { border: 1px solid #ef4238; border-radius: 2px; background: #ef4238; color: #fff; font: inherit; cursor: pointer; transition: background .18s ease; }.detail-link { padding: 8px 16px; font-size: 13px; white-space: nowrap; }.detail-link:hover, .seat-button:hover { border-color: #d7342b; background: #d7342b; }
.filters { margin-top: 14px; padding: 4px 24px; background: #fff; border: 1px solid #eee; }.filter-row { display: flex; align-items: center; gap: 7px; min-height: 48px; padding: 7px 0; border-bottom: 1px solid #f0f0f0; flex-wrap: wrap; }.filter-row:last-child { border-bottom: 0; }.filter-label { width: 78px; flex: 0 0 auto; color: #666; font-size: 14px; }.city-select { width: 112px; }.location-note { margin-left: 4px; color: #999; font-size: 13px; }.filter-chip { min-width: 50px; padding: 5px 10px; border: 0; border-radius: 2px; background: transparent; color: #333; font: inherit; font-size: 14px; line-height: 22px; cursor: pointer; }.filter-chip:hover { color: #ef4238; }.filter-chip.active { background: #ef4238; color: #fff; }.filter-chip.disabled { color: #aaa; cursor: not-allowed; }
.cinema-results { margin-top: 18px; background: #fff; border: 1px solid #eee; }.results-heading { display: flex; align-items: baseline; justify-content: space-between; min-height: 61px; padding: 0 24px; border-bottom: 1px solid #eee; }.results-heading h2 { color: #333; font-size: 18px; font-weight: 500; }.results-heading h2 span { margin-left: 7px; color: #999; font-size: 13px; font-weight: 400; }.results-heading p { color: #999; font-size: 13px; }.cinema-list { padding: 0 24px; }
.cinema-item { display: flex; align-items: center; gap: 24px; min-height: 128px; padding: 20px 0; border-bottom: 1px solid #eee; }.cinema-item:last-child { border-bottom: 0; }.cinema-info { min-width: 0; flex: 1; }.cinema-name { max-width: 100%; padding: 0; overflow: hidden; border: 0; background: transparent; color: #333; font: inherit; font-size: 17px; font-weight: 500; text-align: left; text-overflow: ellipsis; white-space: nowrap; cursor: pointer; }.cinema-name:hover { color: #ef4238; }.cinema-info p { margin-top: 10px; overflow: hidden; color: #777; font-size: 13px; text-overflow: ellipsis; white-space: nowrap; }.tags { display: flex; gap: 6px; margin-top: 10px; flex-wrap: wrap; }.cinema-tag { display: inline-flex; align-items: center; min-height: 21px; padding: 0 5px; border: 1px solid #f6b6b1; border-radius: 2px; color: #ef4238; font-size: 12px; line-height: 19px; }.cinema-tag--muted { border-color: #ddd; color: #888; }
.cinema-price { min-width: 92px; color: #ef4238; text-align: right; white-space: nowrap; }.cinema-price em, .session-price em { font-style: normal; font-size: 14px; }.cinema-price b, .session-price b { margin-left: 1px; font-size: 22px; font-weight: 500; }.cinema-price span { margin-left: 3px; font-size: 13px; }.cinema-price small { display: block; margin-top: 6px; color: #999; font-size: 12px; }.seat-button { min-width: 88px; padding: 8px 12px; font-size: 14px; }
@media (max-width: 720px) { .cinema-page { margin: 0 -10px 24px; }.breadcrumb { padding: 0 12px; }.movie-context { padding: 14px; }.movie-context p { line-height: 1.5; }.detail-link { display: none; }.filters { padding: 4px 14px; }.filter-label { width: 66px; }.location-note { width: calc(100% - 66px); margin-left: 66px; }.results-heading { padding-right: 14px; padding-left: 14px; }.results-heading p { display: none; }.cinema-list { padding: 0 14px; }.cinema-item { gap: 12px; flex-wrap: wrap; }.cinema-info { width: 100%; flex-basis: 100%; }.cinema-price { margin-left: auto; } }
</style>
