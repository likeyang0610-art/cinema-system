<template>
  <div v-loading="loading" class="concert-detail">
    <el-page-header content="演出详情" @back="$router.push('/concerts')" />
    <el-alert v-if="error" :title="error" type="error" :closable="false" show-icon />
    <template v-if="event">
      <section class="detail-hero"><div class="live-mark">LIVE<br>ON STAGE</div><div><el-tag effect="dark">演唱会</el-tag><h1>{{ event.title }}</h1><p>{{ event.artistName }} · {{ event.agencyName }}</p><p class="description">{{ event.description || '期待与你在现场相见。' }}</p></div></section>
      <el-card class="ticket-panel" shadow="never">
        <h2>选择你的现场</h2><p class="muted">按票档购票，每单最多 6 张；下单后保留 15 分钟，最迟在售票截止前支付。</p>
        <h3>演出场次</h3>
        <div class="choice-row"><button v-for="s in event.sessions" :key="s.id" class="choice" :class="{chosen: sessionId === s.id}" @click="sessionId=s.id; tierId=null"><strong>{{ formatDate(s.showTime) }}</strong><span>{{ s.city }} · {{ s.venue }}</span><small>{{ saleText(s) }}</small></button></div>
        <template v-if="session"><h3>选择票档</h3><div class="choice-row"><button v-for="t in session.tiers" :key="t.id" class="choice tier" :class="{chosen: tierId===t.id}" :disabled="t.remaining < 1" @click="tierId=t.id"><strong>{{ t.name }} · ¥{{ money(t.price) }}</strong><span>剩余 {{ t.remaining }} 张</span></button></div><el-empty v-if="!session.tiers.length" description="该场次尚未配置票档" /></template>
        <div class="checkout"><div><span>张数</span><el-input-number v-model="quantity" :min="1" :max="Math.min(6, Number(tier?.remaining || 6))" :precision="0" /><strong>合计 ¥{{ money(total) }}</strong></div><el-button type="primary" size="large" :loading="creating" :disabled="!tier || !canBuy || quantity > tier.remaining" @click="createOrder">提交订单</el-button></div>
        <p class="muted">开场前可整单退票，已使用优惠券不返还。微信与支付宝为课程演示支付。</p>
        <el-empty v-if="!event.sessions.length" description="暂无可购买的未来场次" />
      </el-card>
    </template>
    <el-dialog v-model="payVisible" title="支付演唱会订单" width="480px" :close-on-click-modal="false">
      <el-alert title="已为你预占票数。关闭后可在“我的订单”继续支付或取消。" type="info" :closable="false" />
      <p class="pay-row">订单金额 <strong>¥{{ money(order?.originalPrice) }}</strong></p>
      <el-radio-group v-model="method" class="pay-options"><el-radio value="WALLET" border>钱包（¥{{ money(wallet.balance) }}）</el-radio><el-radio value="WECHAT" border>微信</el-radio><el-radio value="ALIPAY" border>支付宝</el-radio></el-radio-group>
      <el-select v-model="couponId" clearable placeholder="选择优惠券（可选）" style="width:100%"><el-option v-for="c in coupons" :key="c.id" :value="c.id" :label="`${c.name} · ${c.couponType==='DISCOUNT' ? Number(c.discountRate)*10+'折' : '减 ¥'+c.amount}`" /></el-select>
      <p class="pay-row">实付 <strong>¥{{ money(payable) }}</strong></p>
      <template #footer><el-button @click="payVisible=false; $router.push('/orders')">稍后支付</el-button><el-button type="primary" :loading="paying" @click="pay">确认支付</el-button></template>
    </el-dialog>
  </div>
</template>
<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { concertApi } from '../api/concert'
import { accountApi, orderApi } from '../api'
import { useUserStore } from '../stores/user'
const route=useRoute(), router=useRouter(), store=useUserStore()
const loading=ref(false), error=ref(''), event=ref(null), sessionId=ref(null), tierId=ref(null), quantity=ref(1), creating=ref(false), paying=ref(false), payVisible=ref(false), order=ref(null), wallet=ref({balance:0,coupons:[]}), method=ref('WALLET'), couponId=ref(null), now=ref(Date.now())
let timer
const session=computed(()=>event.value?.sessions.find(s=>s.id===sessionId.value))
const tier=computed(()=>session.value?.tiers.find(t=>t.id===tierId.value))
const total=computed(()=>Number(tier.value?.price || 0)*quantity.value)
const timestamp=v=>new Date(String(v).replace(' ','T')).getTime()
const canBuy=computed(()=>session.value && timestamp(session.value.saleStart)<=now.value && now.value<timestamp(session.value.saleEnd))
const coupons=computed(()=>(wallet.value.coupons || []).filter(c=>Number(c.status)===0 && Number(c.minAmount || 0)<=Number(order.value?.originalPrice || 0)))
const payable=computed(()=>{const price=Number(order.value?.originalPrice || 0), c=coupons.value.find(c=>c.id===couponId.value);return !c?price:Math.max(0,c.couponType==='DISCOUNT'?price*Number(c.discountRate):price-Number(c.amount))})
const money=v=>Number(v || 0).toFixed(2)
const formatDate=v=>String(v || '').replace('T',' ').slice(0,16)
const saleText=s=>timestamp(s.saleStart)>now.value?'开售：'+formatDate(s.saleStart):timestamp(s.saleEnd)<=now.value?'已停售':'售票中 · 截止 '+formatDate(s.saleEnd)
async function load(){loading.value=true;error.value='';try{event.value=await concertApi.detail(route.params.id);if(!sessionId.value)sessionId.value=event.value.sessions[0]?.id}catch(e){error.value=e.message}finally{loading.value=false}}
async function createOrder(){
  if(!store.isLogin)return router.push({path:'/login',query:{redirect:route.fullPath}})
  creating.value=true
  try{
    const res=await orderApi.create({orderType:'CONCERT',ticketTierId:tierId.value,quantity:quantity.value})
    if(res.data.code!==200)throw new Error(res.data.message)
    order.value=res.data.data;couponId.value=null
    try{const w=await accountApi.wallet();if(w.data.code!==200)throw new Error(w.data.message);wallet.value=w.data.data;payVisible.value=true}
    catch(e){ElMessage.warning('订单已创建，请前往我的订单支付');router.push('/orders')}
    await load()
  }catch(e){ElMessage.error(e.response?.data?.message || e.message)}finally{creating.value=false}
}
async function pay(){paying.value=true;try{const res=await orderApi.pay(order.value.id,{paymentMethod:method.value,couponId:couponId.value});if(res.data.code!==200)throw new Error(res.data.message);ElMessage.success('购票成功，可在我的订单查看');payVisible.value=false;router.push('/orders')}catch(e){ElMessage.error(e.response?.data?.message || e.message)}finally{paying.value=false}}
onMounted(()=>{load();timer=setInterval(()=>{now.value=Date.now()},1000)})
onBeforeUnmount(()=>clearInterval(timer))
</script>
<style scoped>
.detail-hero{display:flex;gap:32px;align-items:center;margin:28px 0;padding:34px;background:linear-gradient(120deg,#202643,#5a375b);border-radius:18px;color:#fff}.live-mark{flex-shrink:0;width:160px;height:180px;display:grid;place-items:center;border:1px solid #f1b8a5;line-height:1.5;text-align:center;font-size:24px;letter-spacing:4px;color:#ffcfb6}.detail-hero h1{font-size:30px;margin:14px 0}.description{white-space:pre-wrap;line-height:1.8;margin-top:14px;color:#d9d5e1}.ticket-panel{border-radius:16px}.ticket-panel h2{margin-bottom:10px}.ticket-panel h3{font-size:16px;margin:24px 0 12px}.muted{color:#9296a1;line-height:1.8;font-size:13px}.choice-row{display:flex;gap:12px;flex-wrap:wrap}.choice{display:flex;flex-direction:column;gap:10px;text-align:left;padding:18px 22px;border-radius:10px;background:white;border:1px solid #ddd;cursor:pointer;font-family:inherit;min-width:190px}.choice span,.choice small{color:#858997}.choice.chosen{background:#fff5f3;border-color:#d96363;color:#b74444}.choice:disabled{opacity:.45;cursor:not-allowed}.checkout{display:flex;justify-content:space-between;gap:16px;flex-wrap:wrap;border-top:1px solid #eee;margin-top:28px;padding:24px 0}.checkout>div{display:flex;align-items:center;gap:18px;flex-wrap:wrap}.checkout strong,.pay-row strong{color:#cf4a58;font-size:23px}.pay-row{display:flex;justify-content:space-between;margin:24px 0}.pay-options{display:flex;gap:10px;margin-bottom:22px;flex-wrap:wrap}.pay-options .el-radio{margin:0}@media(max-width:650px){.detail-hero{padding:24px}.live-mark{display:none}.detail-hero h1{font-size:24px}}
</style>
