<template>
  <section class="favorites-page">
    <div class="page-head">
      <div>
        <h1>我的收藏</h1>
        <p>收藏喜欢的影片，方便随时查看详情和安排观影。</p>
      </div>
      <el-button round @click="$router.push('/')">返回首页</el-button>
    </div>

    <div v-loading="loading" class="favorite-grid">
      <article v-for="movie in favorites" :key="movie.id" class="favorite-card" @click="$router.push('/movie/' + movie.id)">
        <div class="poster-wrap">
          <img :src="poster(movie)" :alt="movie.title" />
          <span class="status" :class="'status-' + movie.status">{{ statusText(movie.status) }}</span>
        </div>
        <div class="movie-info">
          <h3>{{ movie.title }}</h3>
          <p>{{ movie.genre || '类型待定' }} · {{ movie.duration || '--' }}分钟</p>
          <div class="movie-meta"><span>★ {{ movie.avgRating || '暂无评分' }}</span><small>{{ movie.releaseDate || '档期待定' }} 上映</small></div>
          <button type="button" class="remove-btn" @click.stop="remove(movie)"><span>♥</span> 取消收藏</button>
        </div>
      </article>
      <el-empty v-if="!loading && !favorites.length" description="暂无收藏影片">
        <el-button type="danger" round @click="$router.push('/')">去首页看看</el-button>
      </el-empty>
    </div>
  </section>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { accountApi } from '../api'

const favorites = ref([])
const loading = ref(false)
const poster = movie => movie.posterUrl || `/posters/m${movie.id}.svg`
const statusText = status => ({ 0: '已下映', 1: '正在热映', 2: '即将上映' }[status] || '状态未知')

async function loadFavorites() {
  loading.value = true
  try {
    const { data } = await accountApi.favorites()
    favorites.value = data.data || []
  } finally {
    loading.value = false
  }
}

async function remove(movie) {
  const { data } = await accountApi.removeFavorite(movie.id)
  if (data.code !== 200) return ElMessage.error(data.message)
  favorites.value = favorites.value.filter(item => Number(item.id) !== Number(movie.id))
  ElMessage.success('已取消收藏')
}

onMounted(loadFavorites)
</script>

<style scoped>
.favorites-page{min-height:calc(100vh - 104px)}
.page-head{display:flex;align-items:flex-end;justify-content:space-between;margin:8px 0 24px;padding:26px 30px;border-radius:18px;color:#fff;background:linear-gradient(125deg,#222b38,#401e26);box-shadow:0 10px 28px rgba(31,45,61,.14)}
.page-head h1{font-size:30px;margin-bottom:8px}.page-head p{color:#d8dce3;font-size:14px}
.favorite-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:20px;min-height:320px}.favorite-grid :deep(.el-empty){grid-column:1/-1;width:100%}
.favorite-card{min-width:0;overflow:hidden;border-radius:14px;background:#fff;box-shadow:0 5px 18px rgba(31,45,61,.1);cursor:pointer;transition:transform .22s ease,box-shadow .22s ease}.favorite-card:hover{transform:translateY(-4px);box-shadow:0 12px 28px rgba(31,45,61,.16)}
.poster-wrap{position:relative;aspect-ratio:2/3;background:#eef0f3}.poster-wrap img{display:block;width:100%;height:100%;object-fit:cover}.status{position:absolute;top:10px;right:10px;padding:4px 9px;border-radius:12px;background:rgba(48,49,51,.82);color:#fff;font-size:12px}.status-1{background:rgba(240,61,61,.92)}.status-2{background:rgba(64,158,255,.92)}
.movie-info{padding:15px}.movie-info h3{overflow:hidden;white-space:nowrap;text-overflow:ellipsis;font-size:17px;color:#303133}.movie-info p{margin:7px 0;color:#909399;font-size:12px;overflow:hidden;white-space:nowrap;text-overflow:ellipsis}.movie-meta{display:flex;align-items:center;justify-content:space-between;gap:8px}.movie-meta span{color:#e6a23c;font-weight:700}.movie-meta small{color:#909399;white-space:nowrap}
.remove-btn{width:100%;height:36px;margin-top:14px;border:1px solid #f3a3a3;border-radius:18px;background:#fff;color:#e83030;font-family:inherit;cursor:pointer;transition:.2s}.remove-btn:hover{background:#e83030;border-color:#e83030;color:#fff}.remove-btn span{font-size:16px}
@media(max-width:1000px){.favorite-grid{grid-template-columns:repeat(3,minmax(0,1fr))}}@media(max-width:720px){.favorite-grid{grid-template-columns:repeat(2,minmax(0,1fr))}.page-head{align-items:flex-start;gap:16px}}
</style>
