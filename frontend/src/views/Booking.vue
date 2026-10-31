<template>
  <div v-if="data" class="booking">
    <el-page-header @back="$router.back()" content="选座购票" style="margin-bottom:16px" />
    <el-alert type="info" :closable="false" style="margin-bottom:16px">
      <template #title>{{ data.session.movieTitle || '' }} ｜ {{ data.session.cinemaName || '' }} {{ data.session.hallName || '' }} ｜ {{ data.session.showTime }} ｜ ¥{{ data.session.price }} /张</template>
    </el-alert>
    <SeatMap :seats="data.seats" :sold-seat-ids="data.soldSeatIds" @update:selected="onSelect" />
    <div class="bar">
      <span>已选 <b class="num">{{ selected.length }}</b> 张，合计 <b class="price">¥{{ money(total) }}</b></span>
      <el-button type="primary" size="large" :disabled="saleEnded || !selected.length" @click="openPayment">{{ saleEnded ? '场次已开场' : '确认选座' }}</el-button>
    </div>

    <el-dialog v-model="paymentVisible" title="确认订单与支付" width="540px" align-center>
      <div class="order-summary"><span>{{ selected.length }} 张电影票</span><strong>¥{{ money(total) }}</strong></div>
      <h4>支付方式</h4>
      <el-radio-group v-model="paymentMethod" class="payment-methods">
        <el-radio value="WALLET" border><span class="method-icon">👛</span> 钱包余额 <small>¥{{ money(wallet.balance) }}</small></el-radio>
        <el-radio value="WECHAT" border><span class="method-icon">💬</span> 微信支付</el-radio>
        <el-radio value="ALIPAY" border><span class="method-icon">🔵</span> 支付宝</el-radio>
      </el-radio-group>
      <h4>优惠券</h4>
      <el-select v-model="couponId" clearable placeholder="不使用优惠券" style="width:100%">
        <el-option v-for="coupon in availableCoupons" :key="coupon.id" :label="couponLabel(coupon)" :value="coupon.id" />
      </el-select>
      <div class="pay-detail">
        <div><span>商品金额</span><span>¥{{ money(total) }}</span></div>
        <div><span>优惠金额</span><span class="discount">-¥{{ money(discount) }}</span></div>
        <div class="actual"><span>实付</span><strong>¥{{ money(payable) }}</strong></div>
      </div>
      <el-alert v-if="paymentMethod === 'WALLET' && Number(wallet.balance) < payable" title="钱包余额不足，请先充值或选择其他支付方式" type="warning" :closable="false" />
      <template #footer>
        <el-button @click="paymentVisible=false">取消</el-button>
        <el-button type="warning" plain :loading="deferring" :disabled="saleEnded" @click="deferPay">稍后支付</el-button>
        <el-button type="primary" :loading="submitting" :disabled="saleEnded || (paymentMethod === 'WALLET' && Number(wallet.balance) < payable)" @click="submit">支付 ¥{{ money(payable) }}</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="successVisible" title="🎉 购票成功" width="480px" :close-on-click-modal="false" align-center>
      <div v-if="ticket" class="ticket">
        <div class="ticket-top"><div class="t-movie">{{ ticket.movieTitle }}</div><el-tag type="success" size="small">已支付</el-tag></div>
        <div class="ticket-body">
          <div class="t-row"><span class="k">订单号</span><span class="v">{{ ticket.orderNo }}</span></div>
          <div class="t-row"><span class="k">影厅</span><span class="v">{{ ticket.hallName }}</span></div>
          <div class="t-row"><span class="k">影院</span><span class="v">{{ ticket.cinemaName }}</span></div>
          <div class="t-row"><span class="k">场次</span><span class="v">{{ ticket.showTime }}</span></div>
          <div class="t-row"><span class="k">座位</span><span class="v">{{ ticket.seatLabels.join('、') }}</span></div>
          <div class="t-row"><span class="k">支付方式</span><span class="v">{{ methodText(ticket.paymentMethod) }}</span></div>
        </div>
        <div class="ticket-foot"><span v-if="ticket.discount > 0">已优惠 ¥{{ money(ticket.discount) }}，</span>实付 <b>¥{{ money(ticket.total) }}</b></div>
      </div>
      <template #footer><el-button @click="successVisible=false">继续购票</el-button><el-button type="primary" @click="goOrders">查看我的订单</el-button></template>
    </el-dialog>
  </div>
  <el-result v-else-if="loadError" icon="warning" title="该场次已无法购买" :sub-title="loadError">
    <template #extra><el-button type="primary" @click="router.back()">返回选择场次</el-button></template>
  </el-result>
</template>

<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { accountApi, orderApi, sessionApi } from '../api'
import { useUserStore } from '../stores/user'
import SeatMap from '../components/SeatMap.vue'

const route = useRoute()
const router = useRouter()
const store = useUserStore()
const data = ref(null)
const selected = ref([])
const submitting = ref(false)
const deferring = ref(false)
const paymentVisible = ref(false)
const successVisible = ref(false)
const ticket = ref(null)
const wallet = ref({ balance: 0, coupons: [] })
const paymentMethod = ref('WALLET')
const couponId = ref(null)
const pendingOrder = ref(null)
const loadError = ref('')
const nowTimestamp = ref(Date.now())
let clockTimer
const total = computed(() => data.value ? selected.value.length * Number(data.value.session.price) : 0)
const availableCoupons = computed(() => (wallet.value.coupons || []).filter(c => c.status === 0 && Number(c.minAmount || 0) <= total.value))
const chosenCoupon = computed(() => availableCoupons.value.find(c => c.id === couponId.value))
const payable = computed(() => {
  const c = chosenCoupon.value
  if (!c) return total.value
  if (c.couponType === 'DISCOUNT') return Math.max(0, total.value * Number(c.discountRate || 1))
  return Math.max(0, total.value - Number(c.amount || 0))
})
const discount = computed(() => total.value - payable.value)
const saleEnded = computed(() => {
  const showTimestamp = new Date(data.value?.session?.showTime || '').getTime()
  return !Number.isFinite(showTimestamp) || showTimestamp <= nowTimestamp.value
})
const money = value => Number(value || 0).toFixed(2)
const methodText = value => ({ WALLET: '钱包余额', WECHAT: '微信支付', ALIPAY: '支付宝' }[value] || value)
const couponLabel = c => c.couponType === 'DISCOUNT'
  ? (Number(c.discountRate) * 10 + '折 · 满¥' + money(c.minAmount))
  : ('¥' + money(c.amount) + ' · 满¥' + money(c.minAmount))

async function loadSeats() {
  const { data: res } = await sessionApi.seats(route.params.sessionId)
  if (res.code !== 200) throw new Error(res.message)
  data.value = res.data
}

onMounted(async () => {
  clockTimer = window.setInterval(() => { nowTimestamp.value = Date.now() }, 30000)
  try {
    await loadSeats()
  } catch (error) {
    loadError.value = error.response?.data?.message || error.message || '场次已开场或已停售'
  }
})
onBeforeUnmount(() => window.clearInterval(clockTimer))
function onSelect(ids) { selected.value = ids; pendingOrder.value = null }
function goOrders() { successVisible.value = false; router.push('/orders') }
async function openPayment() {
  if (!store.isLogin) { ElMessage.warning('请先登录'); return router.push('/login') }
  if (saleEnded.value) return ElMessage.warning('该场次已开场，不能继续购票')
  const { data: res } = await accountApi.wallet()
  wallet.value = res.data || { balance: 0, coupons: [] }
  couponId.value = null
  paymentVisible.value = true
}
async function deferPay() {
  if (!store.isLogin) { ElMessage.warning('请先登录'); return router.push('/login') }
  if (saleEnded.value || !selected.value.length) return
  deferring.value = true
  try {
    const { data: created } = await orderApi.create({ sessionId: Number(route.params.sessionId), seatIds: selected.value })
    if (created.code !== 200) return ElMessage.error(created.message)
    const expireText = created.data?.expireTime ? `，请在 ${String(created.data.expireTime).replace('T', ' ')} 前完成支付` : '，请在15分钟内完成支付'
    paymentVisible.value = false
    pendingOrder.value = null
    selected.value = []
    await loadSeats()
    ElMessage.success(`座位已锁定${expireText}，可在“我的订单”中继续支付`)
  } catch (e) {
    ElMessage.error(e.response?.data?.message || e.message || '暂存订单失败')
  } finally { deferring.value = false }
}
async function submit() {
  if (saleEnded.value) return ElMessage.warning('该场次已开场，不能继续支付')
  submitting.value = true
  try {
    if (!pendingOrder.value) {
      const { data: created } = await orderApi.create({ sessionId: Number(route.params.sessionId), seatIds: selected.value })
      if (created.code !== 200) return ElMessage.error(created.message)
      pendingOrder.value = created.data
    }
    const { data: paid } = await orderApi.pay(pendingOrder.value.id, { paymentMethod: paymentMethod.value, couponId: couponId.value })
    if (paid.code !== 200) return ElMessage.error(paid.message)
    const seatsById = Object.fromEntries(data.value.seats.map(s => [s.id, s]))
    ticket.value = {
      orderNo: pendingOrder.value.orderNo, movieTitle: data.value.session.movieTitle,
      hallName: data.value.session.hallName, cinemaName: data.value.session.cinemaName,
      showTime: String(data.value.session.showTime || '').replace('T', ' '),
      total: paid.data.totalPrice, discount: paid.data.discountAmount, paymentMethod: paid.data.paymentMethod,
      seatLabels: selected.value.map(id => { const s = seatsById[id]; return s ? (s.rowNo + '排' + s.colNo + '座' + (s.seatType === '情侣座' ? '（情侣座）' : '')) : '' })
    }
    paymentVisible.value = false; successVisible.value = true; ElMessage.success('购票成功！')
    if (paymentMethod.value === 'WALLET') {
      const { data: refreshed } = await accountApi.profile()
      store.updateUser(refreshed.data)
    }
  } catch (e) { ElMessage.error(e.response?.data?.message || '支付失败，订单已保留在“我的订单”中') }
  finally { submitting.value = false }
}
</script>

<style scoped>
.booking { max-width:900px;margin:0 auto }.bar{margin-top:20px;padding:14px 20px;background:#fff;border-radius:8px;display:flex;justify-content:space-between;align-items:center;box-shadow:0 2px 8px rgba(0,0,0,.06)}.num{color:#409eff;font-size:18px}.price{color:#f56c6c;font-size:20px}
.order-summary{display:flex;justify-content:space-between;background:#f5f7fa;padding:15px;border-radius:8px;margin-bottom:20px}.order-summary strong{font-size:22px;color:#f03d3d}.payment-methods{display:grid;grid-template-columns:1fr;gap:10px;width:100%;margin:12px 0 22px}.payment-methods .el-radio{margin:0;width:100%}.method-icon{font-size:19px}.payment-methods small{margin-left:10px;color:#e83030}.booking h4{margin-top:8px}.pay-detail{border-top:1px dashed #ddd;margin-top:20px;padding-top:12px}.pay-detail>div{display:flex;justify-content:space-between;padding:5px}.pay-detail .discount{color:#67c23a}.pay-detail .actual{font-size:16px;border-top:1px solid #eee;margin-top:7px;padding-top:12px}.actual strong{color:#f03d3d;font-size:24px}
.ticket{border:1px dashed #dcdfe6;border-radius:10px;padding:16px;background:#fafafa}.ticket-top{display:flex;justify-content:space-between;align-items:center;margin-bottom:12px}.t-movie{font-size:18px;font-weight:600}.ticket-body .t-row{display:flex;justify-content:space-between;padding:6px 0;border-bottom:1px dashed #eee;font-size:14px}.t-row .k{color:#909399}.t-row .v{text-align:right;max-width:72%}.ticket-foot{margin-top:12px;text-align:right;color:#606266}.ticket-foot b{color:#f56c6c;font-size:22px}
</style>
