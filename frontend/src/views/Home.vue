<template>
  <div class="home">
    <!-- Hero 轮播 -->
        <!-- Hero 轮播：海报铺满 + 按钮浮层 -->
    <el-carousel v-if="heroMovies.length" height="420px" class="hero" :interval="5000" arrow="hover">
      <el-carousel-item v-for="m in heroMovies" :key="m.id">
        <div class="hero-slide" @click="$router.push('/movie/' + m.id)">
          <img class="hero-bg" :src="poster(m)" alt="" />
          <div class="hero-mask"></div>
          <div class="hero-content">
            <div class="hero-badges">
              <el-tag size="small" type="danger" effect="dark">{{ m.genre }}</el-tag>
              <el-tag size="small" :type="languageText(m) === '其他' ? 'warning' : 'success'" effect="dark">{{ languageText(m) }}</el-tag>
              <span class="hero-score">★ {{ m.avgRating }}</span>
            </div>
            <h1 class="hero-title">{{ m.title }}</h1>
            <p class="hero-meta">{{ m.duration }} 分钟 · {{ m.releaseDate }} 上映 · {{ m.offlineDate }} 下架</p>
            <p class="hero-desc">{{ m.description }}</p>
            <div class="hero-actions" @click.stop>
              <el-button class="hero-action-btn" type="danger" size="large" round @click="$router.push('/movie/' + m.id)">查看影片</el-button>
              <el-button class="hero-action-btn favorite-action" :class="{ 'is-favorite': favoriteIds.has(Number(m.id)) }" size="large" round plain @click="favMovie(m)">
                <FavoriteHeart :filled="favoriteIds.has(Number(m.id))" /><span>{{ favoriteIds.has(Number(m.id)) ? '已收藏' : '收藏' }}</span>
              </el-button>
            </div>
          </div>
        </div>
      </el-carousel-item>
    </el-carousel>

    <!-- 正在热映 + 票房榜 -->
    <div class="section hot-section">
      <div class="section-head">
        <h2><span class="bar"></span>正在热映</h2>
        <span class="hint" v-if="keyword">「{{ keyword }}」的搜索结果</span>
        <button class="more-link" @click="goCatalog('hot')">更多 <span>›</span></button>
      </div>
      <div class="content-row">
        <div class="movie-grid">
          <div v-for="m in hotMovies.slice(0, 12)" :key="m.id" class="movie-card" @click="$router.push('/movie/' + m.id)">
            <div class="poster">
              <img :src="poster(m)" alt="" />
              <span class="rating">★ {{ m.avgRating }}</span>
              <span class="genre-tag">{{ m.genre }}</span>
              <span class="language-tag" :class="languageClass(m)">{{ languageText(m) }}</span>
            </div>
            <div class="info">
              <div class="title">{{ m.title }}</div>
              <div class="meta">{{ m.genre }} · {{ m.duration }}分钟</div>
              <div class="offline-line">下架至 {{ m.offlineDate || '待定' }}</div>
              <div class="price">¥{{ m.basePrice }}<span class="card-actions"><button type="button" class="favorite-mini" :class="{ 'is-favorite': favoriteIds.has(Number(m.id)) }" @click.stop="favMovie(m)"><FavoriteHeart :filled="favoriteIds.has(Number(m.id))" />{{ favoriteIds.has(Number(m.id)) ? '已收藏' : '收藏' }}</button><span class="buy">购票</span></span></div>
            </div>
          </div>
        </div>
        <div class="rank-panel">
          <h3>🔥 今日票房榜</h3>
        <div v-for="(r, i) in rank" :key="r.movieId" class="rank-item" @click="goMovieByTitle(r.movieTitle)">
          <div class="rank-item-row">
          <span class="rank-no" :class="{ top: i < 3 }">{{ i + 1 }}</span>
          <span class="rank-title">{{ r.movieTitle }}</span>
          <span class="rank-amount">{{ Number(r.boxOffice) > 0 ? '¥' + Number(r.boxOffice).toLocaleString() : '热映中' }}</span>
          </div>
          <div class="rank-detail" v-if="rankMovie(r)">
            <img class="rank-detail-poster" :src="rankMovie(r).posterUrl" alt="" />
            <div class="rank-detail-info">
              <div class="rank-detail-row">
                <span class="rank-detail-score">★ {{ rankMovie(r).avgRating || '暂无评分' }}</span>
                <span class="rank-detail-meta">{{ rankMovie(r).genre }} · {{ rankMovie(r).duration }}分钟</span>
              </div>
              <p class="rank-detail-desc">{{ rankMovie(r).description }}</p>
            </div>
          </div>
        </div>
        </div>
      </div>
    </div>

    <!-- 即将上映 -->
    <div class="section upcoming-section">
      <div class="section-head">
        <h2><span class="bar upcoming-bar"></span>即将上映</h2>
        <span class="hint">共 {{ upcomingMovies.length }} 部待映影片</span>
        <button class="more-link" @click="goCatalog('upcoming')">更多 <span>›</span></button>
      </div>
      <div class="movie-grid upcoming-grid">
        <div v-for="m in upcomingMovies.slice(0, 12)" :key="m.id" class="movie-card" @click="$router.push('/movie/' + m.id)">
          <div class="poster">
            <img :src="poster(m)" alt="" />
            <span class="upcoming-badge">待映</span>
            <span class="genre-tag">{{ m.genre || '类型待定' }}</span>
            <span class="language-tag" :class="languageClass(m)">{{ languageText(m) }}</span>
          </div>
          <div class="info">
            <div class="title">{{ m.title }}</div>
            <div class="meta">{{ movieMeta(m) }}</div>
            <div class="release-line">
              <span>{{ releaseText(m) }}<small>下架 {{ m.offlineDate || '待定' }}</small></span>
              <span class="detail-entry">详情</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { movieApi, statsApi, accountApi } from '../api'
import { useUserStore } from '../stores/user'
import FavoriteHeart from '../components/FavoriteHeart.vue'

const route = useRoute()
const router = useRouter()
const store = useUserStore()
const hotMovies = ref([])
const upcomingMovies = ref([])
const rank = ref([])
const heroMovies = ref([])
const keyword = ref('')
const favoriteIds = ref(new Set())

async function refreshFavorites() {
  if (!store.isLogin || store.isAdmin) {
    favoriteIds.value = new Set()
    return
  }
  const { data } = await accountApi.favorites()
  favoriteIds.value = new Set((data.data || []).map(movie => Number(movie.id)))
}

function poster(m) { return m.posterUrl || '/posters/m' + m.id + '.svg' }
function languageText(m) { return m.language === '其他' ? '其他' : '中文' }
function languageClass(m) { return languageText(m) === '其他' ? 'language-other' : 'language-chinese' }
function movieMeta(m) {
  const parts = []
  if (m.genre && m.genre !== '待定') parts.push(m.genre)
  if (Number(m.duration) > 0) parts.push(m.duration + '分钟')
  return parts.join(' · ') || '影片资料待公布'
}
function releaseText(m) { return m.releaseDate ? m.releaseDate + ' 上映' : '档期待定' }
function goCatalog(tab) { router.push({ path: '/movies', query: { tab } }) }

async function favMovie(movie) {
  if (!store.isLogin) {
    ElMessage.info('请先登录后收藏影片')
    return router.push({ path: '/login', query: { redirect: '/' } })
  }
  const id = Number(movie.id)
  const next = new Set(favoriteIds.value)
  if (next.has(id)) {
    await accountApi.removeFavorite(id)
    next.delete(id)
    ElMessage.success('已取消收藏')
  } else {
    await accountApi.addFavorite(id)
    next.add(id)
    ElMessage.success('已加入我的收藏')
  }
  favoriteIds.value = next
}

onMounted(async () => {
  keyword.value = route.query.keyword || ''
  const now = new Date()
  const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`
  const [hot, upcoming, box, favoriteResult] = await Promise.all([
    movieApi.list(keyword.value, 1),
    movieApi.list(keyword.value, 2),
    statsApi.boxOffice(today, today, 'time'),
    store.isLogin && !store.isAdmin ? accountApi.favorites() : Promise.resolve(null)
  ])
  favoriteIds.value = new Set((favoriteResult?.data?.data || []).map(movie => Number(movie.id)))
  const rawHot = hot.data.data || []
  const boxRows = box.data.data || []
  const boxMap = new Map(boxRows.map(row => [Number(row.movieId), Number(row.boxOffice) || 0]))
  hotMovies.value = [...rawHot].sort((a, b) => (boxMap.get(Number(b.id)) || 0) - (boxMap.get(Number(a.id)) || 0))
  upcomingMovies.value = upcoming.data.data || []
  rank.value = hotMovies.value.slice(0, 5).map(m => ({
    movieId: m.id,
    movieTitle: m.title,
    boxOffice: boxMap.get(Number(m.id)) || 0
  }))
  heroMovies.value = hotMovies.value.slice(0, 5)
})

// 首页可能在同一路由内完成退出/登录，账号变化时必须清掉旧账号的收藏状态。
watch(() => store.user?.id, async (id, previousId) => {
  if (id === previousId) return
  favoriteIds.value = new Set()
  try { await refreshFavorites() } catch { favoriteIds.value = new Set() }
})

function rankMovie(r) { return hotMovies.value.find(m => m.id === r.movieId) || null }

function goMovieByTitle(title) {
  const m = hotMovies.value.find(x => x.title === title)
  if (m) router.push('/movie/' + m.id)
}
</script>

<style scoped>
.offline-line { margin-top: 4px; color: #f56c6c; font-size: 12px; }
.release-line small { display: block; margin-top: 3px; color: #909399; font-size: 11px; }
.hero { border-radius: 14px; overflow: hidden; margin-bottom: 30px; box-shadow: 0 10px 30px rgba(20,20,60,.25); }
.hero-slide { position: relative; height: 100%; cursor: pointer; overflow: hidden; background: #0b0e1a; }
.hero-bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; object-position: center; transition: transform 5s ease; }
.hero-slide:hover .hero-bg { transform: scale(1.06); }
.hero-mask {
  position: absolute; inset: 0;
  background:
    linear-gradient(90deg, rgba(8,10,20,.92) 0%, rgba(8,10,20,.55) 38%, rgba(8,10,20,.08) 68%, rgba(8,10,20,.28) 100%),
    linear-gradient(0deg, rgba(8,10,20,.85) 0%, rgba(8,10,20,.3) 45%, transparent 72%);
}
.hero-content { position: absolute; left: 64px; bottom: 46px; max-width: 660px; color: #fff; z-index: 2; }
.hero-badges { display: flex; align-items: center; gap: 10px; margin-bottom: 12px; }
.hero-score { color: #ffd04b; font-size: 21px; font-weight: bold; letter-spacing: 1px; text-shadow: 0 2px 8px rgba(0,0,0,.4); }
.hero-title { font-size: 42px; margin: 0 0 8px; letter-spacing: 2px; text-shadow: 0 4px 18px rgba(0,0,0,.55); }
.hero-meta { color: rgba(255,255,255,.85); font-size: 13px; margin: 0 0 12px; }
.hero-desc {
  color: rgba(255,255,255,.92); font-size: 14px; line-height: 1.8; margin: 0 0 20px;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
  text-shadow: 0 2px 10px rgba(0,0,0,.45);
}
.hero-actions { display: flex; gap: 14px; }
.hero-actions .hero-action-btn { width: 150px; height: 52px; padding: 0 22px; font-size: 18px; font-weight: 600; display:inline-flex; align-items:center; justify-content:center; gap:8px; }
.hero-actions .el-button--danger {
  border: none; background: linear-gradient(135deg, #ff5a5a, #e83030);
  box-shadow: 0 8px 22px rgba(240,61,61,.45);
}
.hero-actions .el-button.is-plain { background: rgba(255,255,255,.14); border-color: rgba(255,255,255,.55); color: #fff; backdrop-filter: blur(6px); }
.hero-actions .el-button.is-plain:hover { background: rgba(255,255,255,.26); border-color: #fff; color: #fff; }
.hero-actions .favorite-action.is-favorite { color:#ff4242; }
.hero :deep(.el-carousel__arrow) { background: rgba(0,0,0,.35); }
.hero :deep(.el-carousel__indicators--horizontal .el-carousel__button) { background: #fff; opacity: .5; }
.hero :deep(.el-carousel__indicator.is-active .el-carousel__button) { opacity: 1; }

.section { margin-bottom: 36px; }
.section-head { display: flex; align-items: center; gap: 12px; margin-bottom: 18px; }
.hot-section .section-head { width: calc(100% - 324px); }
.section-head h2 { font-size: 22px; display: flex; align-items: center; gap: 8px; }
.bar { width: 4px; height: 20px; background: #f03d3d; border-radius: 2px; display: inline-block; }
.upcoming-bar { background: #409eff; }
.hint { color: #999; font-size: 13px; }
.more-link {
  margin-left: auto; padding: 4px 0; border: 0; background: transparent;
  color: #f03d3d; font: inherit; font-size: 14px; cursor: pointer;
}
.more-link span { display: inline-block; margin-left: 3px; font-size: 20px; line-height: 12px; vertical-align: -1px; transition: transform .18s; }
.more-link:hover span { transform: translateX(3px); }

.content-row { display: flex; gap: 24px; }
.movie-grid { flex: 1; display: grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap: 18px; }
.upcoming-grid { grid-template-columns: repeat(6, minmax(0, 1fr)); }

.movie-card { cursor: pointer; transition: transform .2s, box-shadow .2s; border-radius: 10px; overflow: hidden; background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,.06); }
.movie-card:hover { transform: translateY(-6px); box-shadow: 0 12px 26px rgba(0,0,0,.16); }
.poster { position: relative; height: 250px; background: linear-gradient(135deg, #30343e, #12141c); }
.poster img { width: 100%; height: 100%; object-fit: cover; display: block; }
.rating { position: absolute; top: 8px; right: 8px; background: rgba(0,0,0,.5); padding: 2px 8px; border-radius: 10px; font-size: 12px; color: #ffd04b; }
.genre-tag { position: absolute; top: 8px; left: 8px; background: rgba(0,0,0,.5); padding: 2px 8px; border-radius: 4px; font-size: 11px; color: #fff; }
.language-tag { position: absolute; left: 8px; bottom: 8px; padding: 2px 8px; border-radius: 9px; font-size: 11px; line-height: 16px; font-weight: 600; }
.language-chinese { background: rgba(64, 158, 255, .92); color: #fff; }
.language-other { background: rgba(230, 162, 60, .94); color: #fff; }
.info { padding: 10px 12px 12px; }
.title { font-size: 15px; font-weight: bold; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.meta { color: #999; font-size: 12px; margin-top: 4px; }
.price { color: #e6a23c; font-weight: bold; margin-top: 6px; display: flex; justify-content: space-between; align-items: center; }
.buy { font-size: 12px; color: #fff; background: #f03d3d; padding: 2px 10px; border-radius: 12px; font-weight: normal; }
.card-actions{display:flex;align-items:center;gap:6px}.favorite-mini{height:22px;padding:0 9px;border:1px solid #f3a3a3;border-radius:12px;background:#fff;color:#8b8f97;font-family:inherit;font-size:12px;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:3px}.favorite-mini :deep(.favorite-heart-icon){width:14px;height:14px}.favorite-mini.is-favorite{color:#e83030;border-color:#e83030}.favorite-mini:hover{color:#fff;background:#e64b4b}
.upcoming-badge { position: absolute; top: 8px; right: 8px; padding: 3px 9px; border-radius: 10px; background: #409eff; color: #fff; font-size: 12px; }
.release-line { display: flex; align-items: center; justify-content: space-between; min-height: 22px; margin-top: 7px; color: #409eff; font-size: 12px; }
.detail-entry { padding: 2px 9px; border: 1px solid #409eff; border-radius: 12px; }


.rank-panel { width: 300px; background: #fff; border-radius: 10px; padding: 16px 18px; box-shadow: 0 2px 8px rgba(0,0,0,.06); align-self: flex-start; }
.rank-panel h3 { font-size: 17px; margin-bottom: 12px; }
.rank-item { display: block; padding: 9px 6px; border-radius: 6px; cursor: pointer; transition: background .15s; }
.rank-item:hover { background: #f5f7fa; }
.rank-item-row { display: flex; align-items: center; gap: 10px; transition: transform .15s; }
.rank-item:hover .rank-item-row { transform: translateX(3px); }
.rank-item:hover .rank-no { transform: scale(1.18); }
.rank-no { width: 22px; height: 22px; border-radius: 4px; background: #e4e7ed; color: #666; font-size: 13px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; transition: transform .2s; }
.rank-no.top { background: #f03d3d; color: #fff; }
.rank-title { flex: 1; font-size: 14px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; transition: color .15s; }
.rank-item:hover .rank-title { color: #f03d3d; }
.rank-amount { color: #e6a23c; font-size: 13px; }
.rank-detail {
  max-height: 0; opacity: 0; overflow: hidden;
  display: flex; gap: 10px; padding: 0 12px; border-radius: 8px;
  background: #fff; border: 1px solid transparent;
  transition: max-height .35s ease, opacity .3s ease, padding .3s ease, margin .3s ease, border-color .3s ease;
}
.rank-item:hover .rank-detail { max-height: 120px; opacity: 1; padding: 10px 12px; margin-top: 8px; border-color: #ebeef5; box-shadow: 0 6px 16px rgba(0,0,0,.08); }
.rank-detail-poster { width: 48px; height: 68px; border-radius: 4px; object-fit: cover; flex-shrink: 0; }
.rank-detail-info { flex: 1; min-width: 0; }
.rank-detail-row { display: flex; align-items: center; gap: 8px; margin-bottom: 6px; }
.rank-detail-score { color: #ffb400; font-size: 13px; font-weight: bold; }
.rank-detail-meta { color: #999; font-size: 12px; }
.rank-detail-desc {
  color: #555; font-size: 12px; line-height: 1.6; margin: 0;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}

@media (max-width: 900px) {
  .content-row { flex-direction: column; }
  .rank-panel { width: 100%; }
  .hot-section .section-head { width: 100%; }
  .upcoming-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .hero-slide { padding: 0 24px; gap: 24px; }
}
</style>
