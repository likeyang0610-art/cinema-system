<template>
  <div>
    <h3>我的订单</h3>
    <el-radio-group v-model="orderFilter" style="margin-top:16px" @change="currentPage=1"><el-radio-button value="ALL">全部订单</el-radio-button><el-radio-button value="MOVIE">电影票</el-radio-button><el-radio-button value="CONCERT">演唱会</el-radio-button></el-radio-group>
    <el-table :data="pagedOrders" border stripe class="orders-table" table-layout="fixed">
      <el-table-column prop="orderNo" label="订单号" width="180" />
      <el-table-column prop="movieTitle" label="电影 / 演出" width="145" />
      <el-table-column prop="hallName" label="影厅 / 票档" width="110" />
      <el-table-column label="场次时间" width="165">
        <template #default="{ row }">{{ row.showTime }}</template>
      </el-table-column>
      <el-table-column label="座位 / 张数" min-width="150">
        <template #default="{ row }">
          <el-tag v-if="row.orderType === 'CONCERT'" type="success">{{ row.quantity }} 张 · {{ row.tierName }}</el-tag>
          <el-tag v-for="it in row.items" :key="it.id" size="small" style="margin:2px" :type="it.status === 1 ? 'info' : ''" :effect="it.status === 1 ? 'plain' : 'light'">
            {{ it.rowNo }}排{{ it.colNo }}座{{ it.status === 1 ? '（已退）' : '' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="totalPrice" label="金额" width="80">
        <template #default="{ row }">¥{{ row.totalPrice }}</template>
      </el-table-column>
      <el-table-column label="支付方式" width="90">
        <template #default="{ row }">{{ methodText(row.paymentMethod) }}</template>
      </el-table-column>
      <el-table-column label="状态" width="90">
        <template #default="{ row }">
          <div class="order-status-stack">
            <el-tag :type="statusType(row)">{{ statusText(row) }}</el-tag>
            <small v-if="row.status === 0 && !hasStarted(row)" class="pending-expire">{{ pendingExpireText(row) }}</small>
            <el-tag v-if="showStartedTag(row)" type="info" effect="plain" size="small">已开场</el-tag>
          </div>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="220" align="center">
        <template #default="{ row }">
          <el-button v-if="row.status === 0 && !hasStarted(row)" type="success" size="small" @click="openPay(row)">支付</el-button>
          <el-button v-if="row.status === 0 && !hasStarted(row)" size="small" @click="cancel(row)">取消</el-button>
          <el-button v-if="row.status === 1 && !hasStarted(row)" type="warning" size="small" @click="refund(row)">退票</el-button>
          <el-button v-if="row.status === 1 && !hasStarted(row) && row.orderType !== 'CONCERT' && activeItems(row).length > 1" type="warning" plain size="small" @click="openPartialRefund(row)">部分退票</el-button>
          <span v-if="row.status === 1 && hasStarted(row)" class="show-started">已开场</span>
        </template>
      </el-table-column>
    </el-table>
    <el-empty v-if="!orders.length" description="暂无订单，去看场电影吧" />
    <div v-if="filteredOrders.length > pageSize" class="orders-pagination">
      <el-pagination
        v-model:current-page="currentPage"
        background
        layout="total, prev, pager, next"
        :total="filteredOrders.length"
        :page-size="pageSize"
      />
    </div>
    <el-dialog v-model="payVisible" title="支付订单" width="480px">
      <div class="pay-total">订单金额 <strong>¥{{ money(payRow?.originalPrice || payRow?.totalPrice) }}</strong></div>
      <el-radio-group v-model="paymentMethod" class="pay-methods">
        <el-radio value="WALLET" border>👛 钱包（余额 ¥{{ money(wallet.balance) }}）</el-radio>
        <el-radio value="WECHAT" border>💬 微信支付</el-radio>
        <el-radio value="ALIPAY" border>🔵 支付宝</el-radio>
      </el-radio-group>
      <el-select v-model="couponId" clearable placeholder="选择优惠券（可选）" style="width:100%">
        <el-option v-for="c in availableCoupons" :key="c.id" :value="c.id" :label="couponLabel(c)" />
      </el-select>
      <div class="actual-pay">实付 <strong>¥{{ money(payable) }}</strong></div>
      <template #footer><el-button @click="payVisible=false">取消</el-button><el-button type="primary" @click="confirmPay">确认支付</el-button></template>
    </el-dialog>
    <el-dialog v-model="refundVisible" title="选择退票座位" width="480px">
      <el-checkbox-group v-model="refundItemIds" class="refund-items">
        <el-checkbox v-for="it in activeRefundItems" :key="it.id" :label="it.id" border>
          {{ it.rowNo }}排{{ it.colNo }}座　¥{{ money(it.price) }}
        </el-checkbox>
      </el-checkbox-group>
      <div class="refund-total">本次退款 <strong>¥{{ money(refundAmount) }}</strong></div>
      <template #footer><el-button @click="refundVisible=false">取消</el-button><el-button type="warning" :disabled="!refundItemIds.length" @click="confirmPartialRefund">确认退票</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, computed, onBeforeUnmount, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { accountApi, orderApi } from '../api'
import { useUserStore } from '../stores/user'

const store = useUserStore()
const orders = ref([])
const currentPage = ref(1)
const orderFilter = ref('ALL')
const filteredOrders = computed(() => orders.value.filter(o => orderFilter.value==='ALL' || (o.orderType || 'MOVIE')===orderFilter.value))
const pageSize = 30
const nowTimestamp = ref(Date.now())
let clockTimer
const payVisible = ref(false)
const payRow = ref(null)
const wallet = ref({ balance: 0, coupons: [] })
const paymentMethod = ref('WALLET')
const couponId = ref(null)
const refundVisible = ref(false)
const refundRow = ref(null)
const refundItemIds = ref([])
const money = value => Number(value || 0).toFixed(2)
const methodText = value => ({ WALLET: '钱包', WECHAT: '微信', ALIPAY: '支付宝' }[value] || (value ? value : '--'))
const orderAmount = computed(() => Number(payRow.value?.originalPrice || payRow.value?.totalPrice || 0))
const availableCoupons = computed(() => (wallet.value.coupons || []).filter(c => c.status === 0 && Number(c.minAmount || 0) <= orderAmount.value))
const chosenCoupon = computed(() => availableCoupons.value.find(c => c.id === couponId.value))
const payable = computed(() => chosenCoupon.value ? Math.max(0, chosenCoupon.value.couponType === 'DISCOUNT' ? orderAmount.value * Number(chosenCoupon.value.discountRate) : orderAmount.value - Number(chosenCoupon.value.amount)) : orderAmount.value)
const activeRefundItems = computed(() => activeItems(refundRow.value))
const refundAmount = computed(() => activeRefundItems.value.filter(it => refundItemIds.value.includes(it.id)).reduce((sum, it) => sum + Number(it.price || 0), 0))
const couponLabel = c => c.couponType === 'DISCOUNT' ? (Number(c.discountRate) * 10 + '折券') : ('¥' + money(c.amount) + ' 满减券')
const pagedOrders = computed(() => {
  const start = (currentPage.value - 1) * pageSize
  return filteredOrders.value.slice(start, start + pageSize)
})

const statusMap = { 0: ['待支付', 'warning'], 1: ['已支付', 'success'], 2: ['已取消', 'info'], 3: ['已退票', 'danger'], 4: ['未支付', 'info'] }
const effectiveStatus = row => row?.status === 0 && hasStarted(row) ? 4 : row?.status
const statusText = row => (statusMap[effectiveStatus(row)] || ['未知', 'info'])[0]
const statusType = row => (statusMap[effectiveStatus(row)] || ['未知', 'info'])[1]

async function load() {
  if (!store.user) return
  const { data } = await orderApi.my()
  orders.value = data.data || []
  const lastPage = Math.max(1, Math.ceil(orders.value.length / pageSize))
  if (currentPage.value > lastPage) currentPage.value = lastPage
}

async function openPay(row) {
  if (hasStarted(row)) return ElMessage.warning('该场次已开场，订单不能继续支付')
  payRow.value = row
  couponId.value = null
  const { data } = await accountApi.wallet()
  wallet.value = data.data || { balance: 0, coupons: [] }
  payVisible.value = true
}
async function confirmPay() {
  if (hasStarted(payRow.value)) return ElMessage.warning('该场次已开场，订单不能继续支付')
  if (paymentMethod.value === 'WALLET' && Number(wallet.value.balance) < payable.value) return ElMessage.warning('钱包余额不足')
  const { data } = await orderApi.pay(payRow.value.id, { paymentMethod: paymentMethod.value, couponId: couponId.value })
  if (data.code === 200) { ElMessage.success('支付成功'); payVisible.value = false; load() } else ElMessage.error(data.message)
}
async function cancel(row) {
  await ElMessageBox.confirm('确认取消该订单？', '取消')
  const { data } = await orderApi.cancel(row.id)
  data.code === 200 ? (ElMessage.success('已取消'), load()) : ElMessage.error(data.message)
}
async function refund(row) {
  if (hasStarted(row)) return ElMessage.warning('该场次已开场，不能退票')
  const message = row.couponId
    ? '该订单可全部退款，但已使用的优惠券无法返还，是否继续？'
    : '确认退票？退款将原路退回'
  await ElMessageBox.confirm(message, '退票确认', { type: 'warning' })
  const { data } = await orderApi.refund(row.id)
  data.code === 200 ? (ElMessage.success(refundSuccessText(row)), load()) : ElMessage.error(data.message)
}
function activeItems(row) {
  return (row?.items || []).filter(it => Number(it.status || 0) === 0)
}
function openPartialRefund(row) {
  if (hasStarted(row)) return ElMessage.warning('该场次已开场，不能退票')
  if (row.couponId) return ElMessageBox.alert('已使用优惠券，不可部分退款，仅可全退款。', '无法部分退款', { type: 'warning' })
  refundRow.value = row
  refundItemIds.value = []
  refundVisible.value = true
}
async function confirmPartialRefund() {
  if (!refundRow.value || !refundItemIds.value.length) return
  try {
    const { data } = await orderApi.refundItems(refundRow.value.id, refundItemIds.value)
    if (data.code !== 200) return ElMessage.error(data.message)
    ElMessage.success(`已退 ${refundItemIds.value.length} 个座位，退款 ¥${money(refundAmount.value)}`)
    refundVisible.value = false
    await load()
  } catch (e) { ElMessage.error(e.response?.data?.message || '部分退票失败') }
}

function hasStarted(row) {
  const showTimestamp = new Date(row?.showTime || '').getTime()
  return !Number.isFinite(showTimestamp) || showTimestamp <= nowTimestamp.value
}
function showStartedTag(row) {
  return [0, 1, 4].includes(Number(row?.status)) && hasStarted(row)
}
function pendingExpireText(row) {
  const raw = row?.expireTime || row?.createTime
  const timestamp = new Date(String(raw || '').replace(' ', 'T')).getTime()
  if (!Number.isFinite(timestamp)) return '15分钟内支付'
  const remain = Math.max(0, timestamp - nowTimestamp.value - (row?.expireTime ? 0 : 15 * 60 * 1000))
  if (remain <= 0) return '即将取消'
  const minutes = Math.floor(remain / 60000)
  const seconds = Math.floor((remain % 60000) / 1000)
  return `剩余 ${minutes}分${String(seconds).padStart(2, '0')}秒`
}
function refundSuccessText(row) {
  return ({ WALLET: '退票成功，退款已退回钱包', WECHAT: '退票成功，退款已原路退回微信', ALIPAY: '退票成功，退款已原路退回支付宝' }[String(row.paymentMethod || '').toUpperCase()]
    || '退票成功，退款已按原支付渠道退回')
}

onMounted(() => {
  clockTimer = window.setInterval(() => { nowTimestamp.value = Date.now() }, 30000)
  load()
})
onBeforeUnmount(() => window.clearInterval(clockTimer))
</script>

<style scoped>
.orders-table{width:100%;margin-top:12px}.orders-table :deep(.el-table__body-wrapper),.orders-table :deep(.el-scrollbar__wrap){overflow-x:hidden!important}.orders-table :deep(.el-scrollbar__bar.is-horizontal){display:none!important}.orders-table :deep(.cell){padding-left:8px;padding-right:8px}
.orders-pagination{display:flex;justify-content:flex-end;margin-top:18px}
.show-started{color:#909399;font-size:13px;white-space:nowrap}
.order-status-stack{display:flex;flex-direction:column;align-items:center;gap:5px}.pending-expire{color:#e6a23c;white-space:nowrap}
.pay-total{display:flex;justify-content:space-between;background:#f5f7fa;padding:14px;border-radius:8px}.pay-total strong,.actual-pay strong{color:#f03d3d;font-size:22px}.pay-methods{display:grid;gap:10px;margin:18px 0;width:100%}.pay-methods .el-radio{margin:0}.actual-pay{text-align:right;margin-top:18px;border-top:1px dashed #ddd;padding-top:13px}
.refund-items{display:grid;grid-template-columns:1fr 1fr;gap:10px}.refund-items .el-checkbox{margin:0;width:100%}.refund-total{text-align:right;border-top:1px dashed #ddd;margin-top:18px;padding-top:14px}.refund-total strong{color:#f56c6c;font-size:22px}
</style>
