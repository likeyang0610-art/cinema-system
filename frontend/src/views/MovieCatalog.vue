<template>
  <div class="catalog-page">
    <div class="catalog-hero">
      <div>
        <p>全部影片</p>
        <h1>{{ activeTab === 'hot' ? '正在热映' : '即将上映' }}</h1>
        <span>{{ activeTab === 'hot' ? '按累计票房从高到低排列' : '同步猫眼济南待映片单' }}</span>
      </div>
    <div class="catalog-count"><strong>{{ currentMovies.length }}</strong><span>部影片</span></div>
    </div>

    <div class="catalog-tabs" role="tablist" aria-label="影片状态">
      <button :class="{ active: activeTab === 'hot' }" role="tab" :aria-selected="activeTab === 'hot'" @click="switchTab('hot')">正在热映</button>
      <button :class="{ active: activeTab === 'upcoming' }" role="tab" :aria-selected="activeTab === 'upcoming'" @click="switchTab('upcoming')">即将上映</button>
    </div>

    <section class="catalog-filters" aria-label="影片筛选">
      <div class="filter-line"><span class="filter-label">类型</span><button type="button" class="filter-chip" :class="{ active: selectedGenre === '' }" @click="selectedGenre = ''">全部</button><button v-for="genre in genreOptions" :key="genre" type="button" class="filter-chip" :class="{ active: selectedGenre === genre }" @click="selectedGenre = genre">{{ genre }}</button></div>
      <div class="filter-line"><span class="filter-label">语言</span><button v-for="language in languageOptions" :key="language.value" type="button" class="filter-chip" :class="{ active: selectedLanguage === language.value }" @click="selectedLanguage = language.value">{{ language.label }}</button></div>
      <div class="filter-line movie-search-line">
        <span class="filter-label">影片</span>
        <el-input v-model="movieKeyword" clearable placeholder="输入影片名称进行筛选" class="movie-search-input" />
      </div>
    </section>

    <div v-loading="loading" class="catalog-grid">
      <article v-for="m in currentMovies" :key="m.id" class="catalog-card" @click="router.push('/movie/' + m.id)">
        <div class="poster">
          <img :src="poster(m)" :alt="m.title" />
          <span class="state-badge" :class="activeTab">{{ activeTab === 'hot' ? '热映' : '待映' }}</span>
          <span v-if="activeTab === 'hot'" class="score">★ {{ Number(m.avgRating) > 0 ? m.avgRating : '暂无' }}</span>
        </div>
        <div class="card-body">
          <h2 :title="m.title">{{ m.title }}</h2>
          <p class="movie-line"><span>{{ movieMeta(m) }}</span><span class="language-tag" :class="languageClass(m)">{{ languageText(m) }}</span></p>
          <p class="offline-date">{{ activeTab === 'hot' ? '下架至 ' : '预计下架 ' }}{{ m.offlineDate || '待定' }}</p>
          <div v-if="activeTab === 'hot'" class="card-bottom hot-bottom">
            <span class="box-office">票房 {{ boxOfficeText(m) }}</span>
            <span class="buy-entry">购票</span>
          </div>
          <div v-else class="card-bottom upcoming-bottom">
            <span>{{ releaseText(m) }}</span>
            <span class="detail-entry">详情</span>
          </div>
        </div>
      </article>
    </div>
    <el-empty v-if="!loading && !currentMovies.length" description="暂无影片" />
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { movieApi, statsApi } from '../api'

const route = useRoute()
const router = useRouter()
const activeTab = ref(route.query.tab === 'upcoming' ? 'upcoming' : 'hot')
const hotMovies = ref([])
const upcomingMovies = ref([])
const boxMap = ref(new Map())
const loading = ref(true)
const selectedGenre = ref('')
const selectedLanguage = ref('')
const movieKeyword = ref('')
const genreOptions = ['动作', '喜剧', '爱情', '科幻', '动画', '剧情', '悬疑', '恐怖', '犯罪', '冒险', '战争', '历史', '家庭', '纪录片']
const languageOptions = [{ label: '全部', value: '' }, { label: '中文', value: '中文' }, { label: '其他', value: '其他' }]
const tabMovies = computed(() => activeTab.value === 'hot' ? hotMovies.value : upcomingMovies.value)
const currentMovies = computed(() => tabMovies.value.filter(m => {
  const genres = String(m.genre || '').split('/').map(item => item.trim()).filter(Boolean)
  const keyword = movieKeyword.value.trim().toLowerCase()
  const title = String(m.title || '').toLowerCase()
  return (!selectedGenre.value || genres.includes(selectedGenre.value))
    && (!selectedLanguage.value || languageText(m) === selectedLanguage.value)
    && (!keyword || title.includes(keyword))
}))

function poster(m) { return m.posterUrl || '/posters/m' + m.id + '.svg' }
function releaseText(m) { return m.releaseDate ? m.releaseDate + ' 上映' : '档期待定' }
function movieMeta(m) {
  const parts = []
  if (m.genre && m.genre !== '待定') parts.push(m.genre)
  if (Number(m.duration) > 0) parts.push(m.duration + '分钟')
  return parts.join(' · ') || '影片资料待公布'
}
function languageText(m) { return m.language === '其他' ? '其他' : '中文' }
function languageClass(m) { return languageText(m) === '其他' ? 'language-other' : 'language-chinese' }
function boxOfficeText(m) {
  const value = boxMap.value.get(Number(m.id)) || 0
  return value > 0 ? '¥' + value.toLocaleString() : '暂无数据'
}
function switchTab(tab) {
  activeTab.value = tab
  router.replace({ path: '/movies', query: { tab } })
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

watch(() => route.query.tab, value => {
  activeTab.value = value === 'upcoming' ? 'upcoming' : 'hot'
})

onMounted(async () => {
  loading.value = true
  try {
    const [hot, upcoming, box] = await Promise.all([movieApi.list('', 1), movieApi.list('', 2), statsApi.boxOffice()])
    boxMap.value = new Map((box.data.data || []).map(row => [Number(row.movieId), Number(row.boxOffice) || 0]))
    hotMovies.value = [...(hot.data.data || [])].sort((a, b) => (boxMap.value.get(Number(b.id)) || 0) - (boxMap.value.get(Number(a.id)) || 0))
    upcomingMovies.value = upcoming.data.data || []
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.catalog-page { padding-bottom: 42px; }
.catalog-hero {
  display: flex; align-items: flex-end; justify-content: space-between; min-height: 178px;
  margin-bottom: 22px; padding: 34px 42px; border-radius: 14px; overflow: hidden;
  background: linear-gradient(120deg, #171d2a, #29364f 60%, #344b70); color: #fff;
  box-shadow: 0 10px 28px rgba(20, 30, 50, .18);
}
.catalog-hero p { margin: 0 0 6px; color: #8fbff5; font-size: 13px; letter-spacing: 3px; }
.catalog-hero h1 { margin: 0 0 9px; font-size: 34px; }
.catalog-hero div > span { color: rgba(255,255,255,.7); font-size: 14px; }
.catalog-count { display: flex; align-items: baseline; gap: 8px; }
.catalog-count strong { color: #ffd04b; font-size: 42px; line-height: 1; }
.catalog-count span { color: rgba(255,255,255,.75); }
.catalog-tabs { display: flex; justify-content: center; gap: 46px; margin-bottom: 25px; border-bottom: 1px solid #e4e7ed; }
.catalog-tabs button { position: relative; padding: 13px 10px; border: 0; background: transparent; color: #606266; font: inherit; font-size: 16px; cursor: pointer; }
.catalog-tabs button.active { color: #f03d3d; font-weight: 600; }
.catalog-tabs button.active::after { position: absolute; right: 0; bottom: -1px; left: 0; height: 3px; border-radius: 3px; background: #f03d3d; content: ''; }
.catalog-filters { margin-bottom: 24px; padding: 10px 18px; border: 1px solid #ebeef5; border-radius: 8px; background: #fff; }
.filter-line { display: flex; align-items: center; gap: 6px; min-height: 42px; flex-wrap: wrap; }
.filter-line + .filter-line { border-top: 1px solid #f2f3f5; }
.movie-search-line { padding: 7px 0; }
.filter-label { width: 42px; color: #909399; font-size: 13px; }
.movie-search-input { width: min(360px, 100%); }
.filter-chip { min-width: 48px; padding: 5px 11px; border: 0; border-radius: 14px; background: transparent; color: #606266; font: inherit; font-size: 13px; cursor: pointer; }
.filter-chip:hover { color: #f03d3d; }
.filter-chip.active { background: #f03d3d; color: #fff; }
.catalog-grid { display: grid; min-height: 260px; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 22px 18px; }
.catalog-card { overflow: hidden; border-radius: 10px; background: #fff; cursor: pointer; box-shadow: 0 2px 10px rgba(0,0,0,.07); transition: transform .2s, box-shadow .2s; }
.catalog-card:hover { transform: translateY(-6px); box-shadow: 0 14px 28px rgba(0,0,0,.15); }
.poster { position: relative; height: 250px; overflow: hidden; background: #242936; }
.poster img { width: 100%; height: 100%; object-fit: cover; transition: transform .35s; }
.catalog-card:hover .poster img { transform: scale(1.04); }
.state-badge { position: absolute; top: 9px; left: 9px; padding: 3px 9px; border-radius: 10px; color: #fff; font-size: 12px; }
.state-badge.hot { background: #f03d3d; }
.state-badge.upcoming { background: #409eff; }
.score { position: absolute; right: 9px; bottom: 9px; padding: 3px 8px; border-radius: 9px; background: rgba(0,0,0,.58); color: #ffd04b; font-size: 12px; }
.card-body { padding: 11px 12px 13px; }
.card-body h2 { margin: 0; overflow: hidden; font-size: 15px; text-overflow: ellipsis; white-space: nowrap; }
.card-body p { min-height: 18px; margin: 5px 0 0; overflow: hidden; color: #999; font-size: 12px; text-overflow: ellipsis; white-space: nowrap; }
.card-body p.movie-line { display: flex; align-items: center; justify-content: space-between; gap: 6px; }
.movie-line > span:first-child { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.language-tag { flex: 0 0 auto; padding: 1px 6px; border-radius: 8px; font-size: 11px; line-height: 17px; }
.language-chinese { background: #ecf5ff; color: #409eff; }
.language-other { background: #fdf6ec; color: #e6a23c; }
.card-body p.offline-date { color: #f56c6c; }
.card-bottom { display: flex; align-items: center; justify-content: space-between; min-height: 23px; margin-top: 8px; font-size: 12px; }
.box-office { overflow: hidden; color: #e6a23c; text-overflow: ellipsis; white-space: nowrap; }
.buy-entry { padding: 2px 9px; border-radius: 11px; background: #f03d3d; color: #fff; }
.upcoming-bottom { color: #409eff; }
.detail-entry { padding: 2px 9px; border: 1px solid #409eff; border-radius: 11px; }
@media (max-width: 1100px) { .catalog-grid { grid-template-columns: repeat(4, minmax(0, 1fr)); } }
@media (max-width: 720px) {
  .catalog-hero { min-height: 150px; padding: 28px 24px; }
  .catalog-count strong { font-size: 32px; }
  .catalog-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
</style>
