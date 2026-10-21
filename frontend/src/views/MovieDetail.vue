<template>
  <div v-if="movie">
    <div class="breadcrumb"><el-link :underline="false" @click="$router.push('/')">首页</el-link><span>/</span><span>电影</span><span>/</span><b>{{ movie.title }}</b></div>
    <div class="banner">
      <div class="banner-glow"></div>
      <div class="banner-poster"><img :src="posterUrl" alt="" /></div>
      <div class="banner-info">
        <h1>{{ movie.title }}</h1>
        <div class="banner-tags">
          <el-tag type="danger" effect="dark">{{ movie.genre }}</el-tag>
          <el-tag :type="languageText(movie) === '其他' ? 'warning' : 'success'" effect="dark">{{ languageText(movie) }}</el-tag>
          <span class="score">★ {{ avgRating }}</span>
          <span class="meta">{{ movie.duration ? movie.duration + ' 分钟 · ' : '' }}{{ movie.releaseDate || '档期待定' }} 上映 · {{ movie.offlineDate || '待定' }} 下架</span>
        </div>
        <p class="desc">{{ movie.description }}</p>
        <div class="banner-actions">
          <el-button v-if="canEnterPurchase" class="banner-action-btn" type="danger" size="large" round @click="$router.push('/movie/' + movie.id + '/cinemas')">🎫 进入购票</el-button>
          <el-tag v-else-if="movie.status === 2" type="primary" effect="dark" size="large">即将上映 · 上映后开放购票</el-tag>
          <el-button class="banner-action-btn favorite-action" :class="{ 'is-favorite': isFavorite }" size="large" round plain @click="toggleFavorite"><FavoriteHeart :filled="isFavorite" /><span>{{ isFavorite ? '已收藏' : '收藏' }}</span></el-button>
        </div>
      </div>
    </div>

    <el-row :gutter="20" class="body-row">
      <el-col :xs="24" :md="16">
        <el-card shadow="never">
          <template #header><b>🎭 演职人员</b></template>
          <div class="cast-section">
            <div class="director-card">
              <span class="cast-role">导演</span>
              <b>{{ movie.director || '暂无信息' }}</b>
            </div>
            <div class="actor-list">
              <div v-for="actor in actorList" :key="actor" class="actor-card">
                <span class="actor-avatar">
                  <img v-if="!failedActorPhotos.has(actor)" :src="actorPhotoUrl(actor)" :alt="actorName(actor)" @error="markActorPhotoFailed(actor)" />
                  <i v-else>{{ actorName(actor).slice(0, 1) }}</i>
                </span>
                <b>{{ actorName(actor) }}</b>
                <small>{{ actor.startsWith('（配音）') ? '配音演员' : '演员' }}</small>
              </div>
              <span v-if="!actorList.length" class="cast-empty">暂无演员信息</span>
            </div>
          </div>
        </el-card>

        <!-- 写影评 -->
        <el-card shadow="never" style="margin-top:16px">
          <template #header><b>✍️ 写影评</b></template>
          <div v-if="userStore.isLogin" class="review-form">
            <div class="review-form-rate">
              <span>我的评分：</span>
              <el-rate v-model="rating" :max="5" />
            </div>
            <el-input v-model="content" type="textarea" :rows="3" maxlength="500" show-word-limit placeholder="说说你对这部电影的看法吧～" />
            <div class="review-form-actions">
              <el-button type="danger" :loading="submitting" @click="submitReview">发布评价</el-button>
            </div>
          </div>
          <div v-else class="review-form-login">
            <span>登录后才能评价，</span><el-link type="primary" @click="$router.push('/login')">去登录</el-link>
          </div>
        </el-card>
        <!-- 评价 -->
        <el-card shadow="never" style="margin-top:16px">
          <template #header><b>⭐ 观众评价（{{ total }} 条 · 平均 {{ avgRating }} 分）</b></template>
          <div v-for="r in reviews" :key="r.id" class="review-item">
            <div class="review-head">
              <b>{{ r.realName || r.username }}</b>
              <el-rate :model-value="r.rating" disabled size="small" />
              <span class="review-time">{{ r.createTime }}</span>
            </div>
            <p class="review-content">{{ r.content }}</p>
          </div>
          <el-empty v-if="!reviews.length" description="暂无评价，快来抢沙发" />
          <div class="pager" v-if="total > pageSize">
            <el-pagination background layout="prev, pager, next, total" :total="total" :page-size="pageSize" v-model:current-page="page" @current-change="loadReviews" />
          </div>
        </el-card>
      </el-col>

      <el-col :xs="24" :md="8">
        <!-- 影片信息 -->
        <el-card shadow="never">
          <template #header><b>📄 影片信息</b></template>
          <el-descriptions :column="1" border size="small">
            <el-descriptions-item label="导演">{{ movie.director }}</el-descriptions-item>
            <el-descriptions-item label="主演">{{ movie.actors }}</el-descriptions-item>
            <el-descriptions-item label="类型">{{ movie.genre }}</el-descriptions-item>
            <el-descriptions-item label="语言"><el-tag size="small" :type="languageText(movie) === '其他' ? 'warning' : 'success'">{{ languageText(movie) }}</el-tag></el-descriptions-item>
            <el-descriptions-item label="时长">{{ movie.duration ? movie.duration + ' 分钟' : '待公布' }}</el-descriptions-item>
            <el-descriptions-item label="上映日期">{{ movie.releaseDate || '档期待定' }}</el-descriptions-item>
            <el-descriptions-item label="下架日期">{{ movie.offlineDate || '档期待定' }}</el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- 影厅信息 -->
        <el-card shadow="never" style="margin-top:16px">
          <template #header><b>🏛 影厅信息</b></template>
          <div v-for="h in halls" :key="h.hallName" class="hall-item">
            <b>{{ h.hallName }}</b>
            <span>{{ h.hallType }} · {{ h.capacity }} 座</span>
          </div>
          <el-empty v-if="!halls.length" description="暂无排片" :image-size="60" />
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { movieApi, accountApi } from '../api'
import { useUserStore } from '../stores/user'
import { ElMessage } from 'element-plus'
import FavoriteHeart from '../components/FavoriteHeart.vue'

const route = useRoute()
const router = useRouter()
const movie = ref(null)
const sessions = ref([])
const reviews = ref([])
const total = ref(0)
const page = ref(1)
const pageSize = 15

const userStore = useUserStore()
const rating = ref(5)
const content = ref('')
const submitting = ref(false)
const failedActorPhotos = ref(new Set())
const isFavorite = ref(false)

async function refreshFavoriteState() {
  if (!userStore.isLogin || userStore.isAdmin) {
    isFavorite.value = false
    return
  }
  const { data } = await accountApi.favorites()
  const id = Number(route.params.id)
  isFavorite.value = (data.data || []).some(item => Number(item.id) === id)
}

const posterUrl = computed(() => (movie.value ? movie.value.posterUrl || '/posters/m' + movie.value.id + '.svg' : ''))
const avgRating = ref(0)
const canEnterPurchase = computed(() => Number(movie.value?.status) === 1 || sessions.value.length > 0)
const halls = computed(() => {
  const map = {}
  sessions.value.forEach(s => { map[s.hallName] = { hallName: s.hallName, hallType: s.hallType, capacity: s.capacity } })
  return Object.values(map)
})
const actorList = computed(() => (movie.value?.actors || '').split(/[、，,\/]/).map(item => item.trim()).filter(Boolean))

function actorName(actor) { return actor.replace(/^（配音）/, '').trim() }
function languageText(m) { return m?.language === '其他' ? '其他' : '中文' }
function actorPhotoUrl(actor) { return `/actors/${encodeURIComponent(actorName(actor))}.jpg` }
function markActorPhotoFailed(actor) {
  const next = new Set(failedActorPhotos.value)
  next.add(actor)
  failedActorPhotos.value = next
}

onMounted(async () => {
  const id = route.params.id
  const [d, s, favoriteResult] = await Promise.all([
    movieApi.detail(id),
    movieApi.sessions(id),
    userStore.isLogin && !userStore.isAdmin ? accountApi.favorites() : Promise.resolve(null)
  ])
  movie.value = d.data.data
  sessions.value = s.data.data || []
  isFavorite.value = (favoriteResult?.data?.data || []).some(item => Number(item.id) === Number(id))
  loadReviews(1)
})

watch(() => userStore.user?.id, async (id, previousId) => {
  if (id === previousId) return
  try { await refreshFavoriteState() } catch { isFavorite.value = false }
})

async function toggleFavorite() {
  if (!userStore.isLogin) {
    ElMessage.info('请先登录后收藏影片')
    return router.push({ path: '/login', query: { redirect: route.fullPath } })
  }
  if (isFavorite.value) {
    await accountApi.removeFavorite(movie.value.id)
    isFavorite.value = false
    ElMessage.success('已取消收藏')
  } else {
    await accountApi.addFavorite(movie.value.id)
    isFavorite.value = true
    ElMessage.success('已加入我的收藏')
  }
}

async function loadReviews(p) {
  page.value = p || 1
  const r = await movieApi.reviews(route.params.id, page.value, pageSize)
  const data = r.data.data || {}
  reviews.value = data.list || []
  total.value = data.total || 0
  avgRating.value = data.avgRating || 0
}

async function submitReview() {
  if (!userStore.isLogin) return ElMessage.warning('请先登录')
  if (!rating.value || rating.value < 1 || rating.value > 5) return ElMessage.warning('请选择 1-5 星评分')
  if (!content.value || !content.value.trim()) return ElMessage.warning('请填写评价内容')
  submitting.value = true
  try {
    const { data } = await movieApi.createReview(movie.value.id, { rating: rating.value, content: content.value.trim() })
    if (data.code === 200) {
      ElMessage.success('评价成功，感谢分享！')
      content.value = ''
      rating.value = 5
      await loadReviews(1)
    } else {
      ElMessage.error(data.message)
    }
  } catch (e) {
    ElMessage.error(e.response?.data?.message || '发布失败，请稍后再试')
  } finally {
    submitting.value = false
  }
}</script>

<style scoped>
.banner {
  position: relative; display: flex; align-items: center; gap: 40px;
  min-height: 388px; padding: 38px 74px; border-radius: 0; overflow: hidden;
  background: linear-gradient(105deg, #30264e 0%, #4a386a 100%);
  color: #fff; box-shadow: none;
}
.banner-glow {
  position: absolute; right: -60px; top: -60px; width: 380px; height: 380px; border-radius: 50%;
  background: radial-gradient(circle, rgba(255,90,90,.3), transparent 70%); filter: blur(8px);
}
.banner-poster {
  width: 250px; height: 340px; border-radius: 0; overflow: hidden; flex-shrink: 0;
  box-shadow: 0 12px 30px rgba(0,0,0,.48);
}
.banner-poster img { width: 100%; height: 100%; object-fit: cover; }
.banner-info { flex: 1; position: relative; z-index: 1; }
.banner-info h1 { font-size: 42px; margin-bottom: 20px; letter-spacing: 2px; }
.banner-tags { display: flex; align-items: center; gap: 12px; margin-bottom: 16px; }
.score { color: #ffd04b; font-size: 22px; font-weight: bold; }
.meta { color: #a9b0bb; font-size: 14px; }
.desc { color: #d3cbdf; font-size: 16px; line-height: 1.9; margin-bottom: 26px; max-width: 640px; }
.banner-actions{display:flex;align-items:center;gap:12px}.banner-actions .banner-action-btn{width:160px;height:52px;padding:0 20px;display:inline-flex;align-items:center;justify-content:center;gap:8px;font-size:16px;font-weight:600}.banner-actions .el-button.is-plain{color:#fff;background:rgba(255,255,255,.12);border-color:rgba(255,255,255,.55)}.banner-actions .el-button.is-plain:hover{background:rgba(255,255,255,.24);border-color:#fff}.banner-actions .favorite-action.is-favorite{color:#ff4242}
.breadcrumb { display: flex; gap: 10px; align-items: center; color: #606266; font-size: 14px; padding: 12px 4px 16px; }
.breadcrumb .el-link { color: #f03d3d; }

.body-row { margin-top: 22px; }
.review-item { padding: 12px 4px; border-bottom: 1px dashed #ebeef5; }
.review-item:last-child { border-bottom: none; }
.review-head { display: flex; align-items: center; gap: 12px; }
.review-time { color: #999; font-size: 12px; margin-left: auto; }
.review-content { color: #555; font-size: 14px; margin-top: 8px; line-height: 1.7; }
.hall-item { display: flex; justify-content: space-between; padding: 10px 2px; border-bottom: 1px dashed #ebeef5; color: #555; }
.hall-item:last-child { border-bottom: none; }
.pager { margin-top: 14px; display: flex; justify-content: center; }
@media (max-width: 768px) { .banner { flex-direction: column; padding: 28px; align-items: flex-start; } .banner-poster { width: 180px; height: 250px; } .banner-info h1 { font-size: 32px; } }
.review-form-rate { display: flex; align-items: center; gap: 10px; margin-bottom: 12px; color: #555; }
.review-form-actions { margin-top: 12px; display: flex; justify-content: flex-end; }
.review-form-login { display: flex; min-height: 22px; padding: 6px 2px; align-items: center; color: #999; font-size: 14px; line-height: 22px; }
.review-form-login > span, .review-form-login .el-link { display: inline-flex; height: 22px; align-items: center; line-height: 22px; }
.cast-section { display: grid; grid-template-columns: 150px 1fr; gap: 18px; }
.director-card { display: flex; min-height: 82px; padding: 14px; border-radius: 8px; background: #fff7f6; flex-direction: column; justify-content: center; gap: 8px; }
.cast-role { color: #f03d3d; font-size: 12px; }
.actor-list { display: flex; gap: 12px; flex-wrap: wrap; }
.actor-card { display: flex; width: 92px; align-items: center; flex-direction: column; gap: 5px; color: #444; }
.actor-avatar { display: flex; width: 58px; height: 58px; overflow: hidden; border-radius: 50%; align-items: center; justify-content: center; background: linear-gradient(135deg, #f76c62, #e53835); color: #fff; font-size: 18px; }
.actor-avatar img { width: 100%; height: 100%; object-fit: cover; }
.actor-avatar i { font-style: normal; }
.actor-card b { max-width: 90px; overflow: hidden; font-size: 13px; text-overflow: ellipsis; white-space: nowrap; }
.actor-card small, .cast-empty { color: #999; font-size: 12px; }
@media (max-width: 560px) { .cast-section { grid-template-columns: 1fr; } }
</style>
