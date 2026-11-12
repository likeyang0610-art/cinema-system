<template>
  <div class="app">
    <el-header class="header" :class="{ 'header--hidden': headerHidden }">
      <div class="brand" @click="$router.push('/')">🎬 影院售票系统</div>
      <div class="search">
        <el-input v-model="keyword" placeholder="搜电影 / 类型" clearable @keyup.enter="doSearch" class="search-input" />
        <button type="button" class="search-btn" @click="doSearch">
          <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"></circle><line x1="21" y1="21" x2="16.5" y2="16.5"></line></svg>
          <span>搜索</span>
        </button>
      </div>
      <div class="nav">
        <el-button text @click="$router.push('/')">电影</el-button>
        <el-button text @click="$router.push('/concerts')">演唱会</el-button>
        <el-button v-if="store.isLogin" text @click="$router.push('/concerts/manage')">演出工作台</el-button>
        <el-button v-if="store.isLogin && !store.isAdmin" text @click="$router.push('/favorites')">我的收藏</el-button>
        <el-button v-if="store.isLogin && !store.isAdmin" text @click="$router.push('/orders')">我的订单</el-button>
        <el-button v-if="store.isAdmin" text @click="$router.push('/admin')">管理后台</el-button>
        <template v-if="store.isLogin">
          <button type="button" class="profile-chip" title="查看个人资料" @click="$router.push('/profile')">
            <el-avatar :size="30" :src="store.user?.avatarUrl || ''"><span class="avatar-letter">{{ profileInitial }}</span></el-avatar>
            <span>{{ store.user?.realName || store.user?.username }}{{ store.isAdmin ? '（管理员）' : '' }}</span>
          </button>
          <el-button text type="danger" @click="logout">退出</el-button>
        </template>
        <el-button v-else type="danger" round size="small" @click="$router.push('/login')">登录</el-button>
      </div>
    </el-header>
    <el-main class="main" :class="{ 'main--profile': $route.path === '/profile' }">
      <router-view />
    </el-main>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onBeforeUnmount } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { useUserStore } from './stores/user'

const store = useUserStore()
const router = useRouter()
const keyword = ref('')
const headerHidden = ref(false)
const profileInitial = computed(() => String(store.user?.realName || store.user?.username || '用').slice(0, 1))
let lastScrollY = 0

function onScroll() {
  const y = window.scrollY
  if (y > 80 && y > lastScrollY) {
    headerHidden.value = true
  } else if (y < lastScrollY || y <= 80) {
    headerHidden.value = false
  }
  lastScrollY = y
}

function doSearch() {
  router.push({ path: '/', query: keyword.value ? { keyword: keyword.value } : {} })
}
function logout() {
  store.logout()
  ElMessage.success('已退出登录')
  router.push('/')
}

onMounted(() => window.addEventListener('scroll', onScroll, { passive: true }))
onBeforeUnmount(() => window.removeEventListener('scroll', onScroll))
</script>

<style>
* { margin: 0; padding: 0; box-sizing: border-box; }
body { font-family: 'Microsoft YaHei', 'PingFang SC', sans-serif; background: #f4f5f7; }
.app { min-height: 100vh; }
.header {
  display: grid;
  grid-template-columns: 1fr 1fr 1fr;
  align-items: center;
  gap: 16px;
  background: linear-gradient(90deg, #171d25, #1f2d3d);
  color: #fff; position: sticky; top: 0; z-index: 100;
  box-shadow: 0 2px 8px rgba(0,0,0,.2);
  transition: transform .3s ease;
}
.header--hidden { transform: translateY(-100%); }
.brand { font-size: 20px; font-weight: bold; cursor: pointer; white-space: nowrap; color: #ffd04b; justify-self: start; }
.search { justify-self: center; width: 100%; max-width: 460px; display: flex; align-items: center; gap: 10px; }
.search .el-input__wrapper { border-radius: 18px; }
.search-btn {
  display: inline-flex; align-items: center; gap: 5px; flex-shrink: 0;
  height: 36px; padding: 0 18px; border: none; border-radius: 18px; cursor: pointer;
  background: linear-gradient(135deg, #ffd04b, #ff9f2e); color: #3a2c00;
  font-size: 14px; font-weight: 600; font-family: inherit;
  transition: transform .2s ease, box-shadow .2s ease, filter .2s ease;
}
.search-btn:hover { transform: translateY(-1px); box-shadow: 0 4px 14px rgba(255,159,46,.5); filter: brightness(1.06); }
.search-btn:active { transform: translateY(0); box-shadow: none; }
.search-btn svg { display: block; }
.nav { justify-self: end; display: flex; align-items: center; gap: 6px; flex-wrap: wrap; justify-content: flex-end; }
.nav .el-button { color: #d0d7de; }
.profile-chip { display:flex; align-items:center; gap:8px; color:#eef2f6; background:rgba(255,255,255,.08); border:1px solid rgba(255,255,255,.16); border-radius:18px; padding:2px 10px 2px 3px; cursor:pointer; font-family:inherit; }
.profile-chip:hover { background:rgba(255,255,255,.16); }
.profile-chip .el-avatar { display:inline-flex; align-items:center; justify-content:center; flex:0 0 30px; line-height:1; }
.profile-chip .avatar-letter { display:flex; width:100%; height:100%; align-items:center; justify-content:center; line-height:1; padding:0; transform:translateY(-.5px); }
.main { padding: 20px 28px; max-width: 1280px; margin: 0 auto; width: 100%; }
.main.main--profile { padding-left: 16px; padding-right: 16px; max-width: 1480px; overflow-x: hidden; }
.header { height:auto!important;min-height:72px;padding:12px 28px;grid-template-columns:auto minmax(160px,1fr) auto; }
@media(max-width:1100px){.header{grid-template-columns:auto 1fr;gap:12px}.nav{grid-column:1/-1;justify-self:start;justify-content:flex-start}.search{justify-self:end}.brand{font-size:18px}}
@media(max-width:600px){.header{padding:12px 16px;grid-template-columns:1fr}.search{justify-self:start;max-width:none}.nav{gap:2px}.main{padding:16px}.nav .el-button{margin-left:0}}
</style>
