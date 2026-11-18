<template>
  <div class="concert-catalog" v-loading="loading">
    <section class="live-hero">
      <div><span class="eyebrow">LIVE · 现场见</span><h1>让喜欢的声音，<br>在眼前发生。</h1><p>发现演唱会，选择场次与票档，奔赴下一次现场。</p></div>
      <div class="hero-disc" aria-hidden="true">♫</div>
    </section>
    <div class="catalog-tools">
      <el-input v-model="keyword" placeholder="搜索演出或艺人" clearable @keyup.enter="load" />
      <el-input v-model="city" placeholder="城市，如济南" clearable @keyup.enter="load" />
      <el-button type="primary" @click="load">查找演出</el-button>
      <el-button @click="$router.push('/concerts/manage')">入驻与演出管理</el-button>
    </div>
    <el-alert v-if="error" :title="error" type="error" show-icon :closable="false" />
    <div class="event-grid">
      <button v-for="event in events" :key="event.id" class="event-card" @click="$router.push(`/concerts/${event.id}`)">
        <div class="event-cover"><img v-if="event.poster_url" :src="event.poster_url" :alt="event.title" @error="event.poster_url = ''" /><span v-else>LIVE<br><b>{{ event.artistName }}</b></span><el-tag effect="dark" type="success">已发布</el-tag></div>
        <div class="event-copy"><small>{{ event.agencyName }}</small><h2>{{ event.title }}</h2><p>{{ event.artistName }}</p><strong>查看场次与票档 →</strong></div>
      </button>
    </div>
    <el-empty v-if="!loading && !error && !events.length" description="暂时没有符合条件的演出，换个关键词看看" />
  </div>
</template>
<script setup>
import { onMounted, ref } from 'vue'
import { concertApi } from '../api/concert'
const events = ref([]), keyword = ref(''), city = ref(''), loading = ref(false), error = ref('')
async function load() {
  loading.value = true; error.value = ''
  try { events.value = await concertApi.list({ keyword: keyword.value, city: city.value }) }
  catch (e) { error.value = e.response?.data?.message || e.message || '演出加载失败' }
  finally { loading.value = false }
}
onMounted(load)
</script>
<style scoped>
.live-hero{position:relative;overflow:hidden;display:flex;justify-content:space-between;align-items:center;padding:42px 48px;border-radius:20px;color:#fff;background:radial-gradient(ellipse at 90% 0%,#c23d71,transparent 55%),linear-gradient(120deg,#151d36,#34346c);margin-bottom:26px}.eyebrow{font-size:13px;letter-spacing:4px;color:#f9bfac}.live-hero h1{font-size:40px;line-height:1.35;margin:16px 0}.live-hero p{color:#d4d6e6}.hero-disc{display:grid;place-items:center;width:210px;height:210px;border-radius:50%;border:30px solid #ffffff15;box-shadow:0 0 0 20px #ffffff08;font-size:100px;color:#ffc6a6;transform:rotate(-15deg)}.catalog-tools{display:flex;gap:12px;margin-bottom:26px;flex-wrap:wrap}.catalog-tools .el-input{width:220px}.event-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:22px;margin-top:20px}.event-card{text-align:left;border:0;border-radius:16px;overflow:hidden;background:#fff;box-shadow:0 5px 20px #18223b0a;cursor:pointer;transition:transform .2s;font-family:inherit}.event-card:hover{transform:translateY(-5px)}.event-cover{position:relative;height:260px;display:grid;place-items:center;background:radial-gradient(at 20% 20%,#f99b76,transparent 70%),linear-gradient(145deg,#524496,#132b4f);color:white}.event-cover img{width:100%;height:100%;object-fit:cover}.event-cover>span:not(.el-tag){font-size:40px;letter-spacing:5px;line-height:1.5}.event-cover>span:not(.el-tag) b{font-size:24px;letter-spacing:1px}.event-cover .el-tag{position:absolute;right:14px;top:14px}.event-copy{padding:22px}.event-copy small{color:#8a8e9a}.event-copy h2{font-size:20px;line-height:1.5;margin:10px 0}.event-copy p{color:#777;margin-bottom:20px}.event-copy strong{font-size:13px;color:#b44264}@media(max-width:700px){.live-hero{padding:28px}.live-hero h1{font-size:28px}.hero-disc{display:none}.catalog-tools .el-input{width:100%}}
</style>
