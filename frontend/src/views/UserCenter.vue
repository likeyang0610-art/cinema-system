<template>
  <div class="center-shell">
    <aside class="side-card">
      <div class="identity">
        <el-avatar :size="72" :src="profile.avatarUrl || ''">{{ initial }}</el-avatar>
        <strong>{{ profile.realName || profile.username }}</strong>
        <span>{{ store.isAdmin ? '系统管理员' : '影院会员' }}</span>
      </div>
      <button :class="{ active: section === 'profile' }" @click="section = 'profile'">👤 个人资料</button>
      <button v-if="!store.isAdmin" :class="{ active: section === 'wallet' }" @click="section = 'wallet'">💳 我的钱包</button>
      <button v-if="!store.isAdmin" :class="{ active: section === 'tasks' }" @click="openTasks">🎁 优惠任务</button>
      <button v-if="store.isAdmin" :class="{ active: section === 'adminTasks' }" @click="section = 'adminTasks'">📣 任务发布</button>
    </aside>

    <main class="content-card">
      <template v-if="section === 'profile'">
        <div class="section-head"><div><h2>个人资料</h2><p>完善资料有助于获得更准确的观影推荐与受众分析。</p></div></div>
        <el-form :model="profile" label-width="90px" class="profile-form">
          <div class="form-grid">
            <el-form-item label="登录账号"><el-input v-model="profile.username" disabled /></el-form-item>
            <el-form-item label="用户名称"><el-input v-model="profile.realName" maxlength="50" placeholder="请输入名称" /></el-form-item>
            <el-form-item label="邮箱"><el-input v-model="profile.email" placeholder="name@example.com" /></el-form-item>
            <el-form-item label="手机号"><el-input v-model="profile.phone" maxlength="20" placeholder="请输入手机号" /></el-form-item>
            <el-form-item label="性别"><el-radio-group v-model="profile.gender"><el-radio value="男">男</el-radio><el-radio value="女">女</el-radio><el-radio value="保密">保密</el-radio></el-radio-group></el-form-item>
            <el-form-item label="年龄"><el-input-number v-model="profile.age" :min="1" :max="120" /></el-form-item>
          </div>
          <el-form-item label="个人头像">
            <el-upload class="avatar-uploader" :show-file-list="false" accept="image/jpeg,image/png,image/gif,image/webp" :http-request="uploadAvatar" :before-upload="beforeAvatarUpload">
              <div class="avatar-upload-box" v-loading="uploadingAvatar">
                <el-avatar v-if="profile.avatarUrl" :size="88" :src="profile.avatarUrl">{{ initial }}</el-avatar>
                <div v-else class="avatar-placeholder">＋<small>选择图片</small></div>
                <span class="avatar-mask">更换头像</span>
              </div>
            </el-upload>
            <el-button v-if="profile.avatarUrl" type="danger" link class="remove-avatar" @click="removeAvatar">移除头像</el-button>
            <span class="upload-tip">支持 JPG、PNG、GIF、WebP，图片不超过 5MB</span>
          </el-form-item>
          <el-form-item><el-button type="primary" :loading="saving" @click="saveProfile">保存资料</el-button></el-form-item>
        </el-form>
      </template>

      <template v-else-if="section === 'wallet'">
        <div class="section-head"><div><h2>我的钱包</h2><p>余额可直接支付电影票，退款会实时退回钱包。</p></div><el-button type="primary" @click="rechargeVisible = true">充值</el-button></div>
        <div class="balance-card"><span>可用余额</span><strong>¥{{ money(wallet.balance) }}</strong><small>积分 {{ wallet.points || 0 }}</small></div>
        <h3 class="sub-title">我的优惠券</h3>
        <div class="coupon-grid">
          <div v-for="coupon in usableCoupons" :key="coupon.id" class="coupon">
            <div class="coupon-value"><template v-if="coupon.couponType === 'DISCOUNT'">{{ Number(coupon.discountRate) * 10 }}折</template><template v-else>¥{{ money(coupon.amount) }}</template></div>
            <div><strong>{{ coupon.name }}</strong><p>满 ¥{{ money(coupon.minAmount) }} 可用</p><small>{{ coupon.expireTime ? coupon.expireTime + ' 到期' : '长期有效' }}</small></div>
          </div>
          <el-empty v-if="!usableCoupons.length" description="暂无优惠券，完成任务即可领取" />
        </div>
        <h3 class="sub-title">收支明细</h3>
        <el-table :data="wallet.transactions || []" stripe>
          <el-table-column prop="createTime" label="时间" width="180" />
          <el-table-column prop="description" label="说明" />
          <el-table-column label="金额" width="120" align="right"><template #default="{ row }"><span :class="Number(row.amount) >= 0 ? 'income' : 'expense'">{{ Number(row.amount) >= 0 ? '+' : '' }}{{ money(row.amount) }}</span></template></el-table-column>
          <el-table-column label="余额" width="120" align="right"><template #default="{ row }">¥{{ money(row.balanceAfter) }}</template></el-table-column>
        </el-table>
        <div class="wallet-pager" v-if="wallet.transactionTotal > transactionPageSize">
          <el-pagination background layout="prev, pager, next, total" :total="wallet.transactionTotal" :page-size="transactionPageSize" v-model:current-page="transactionPage" @current-change="loadWallet" />
        </div>
      </template>

      <template v-else-if="section === 'tasks'">
        <div class="section-head"><div><h2>优惠任务</h2><p>完成任务后，奖励优惠券会自动放入钱包。</p></div></div>
        <div class="task-list">
          <div v-for="task in tasks" :key="task.id" class="task-card">
            <div class="task-icon">🎟️</div>
            <div class="task-main"><h3>{{ task.title }}</h3><p>{{ task.description }}</p><el-progress :percentage="task.claimStatus === 1 ? 100 : Math.min(100, Math.round(Number(task.progress || 0) / Number(task.targetCount || 1) * 100))" /></div>
            <div class="task-reward"><strong>{{ rewardText(task) }}</strong><el-button :disabled="task.claimStatus === 1 || (task.autoDetected && !task.canClaim)" type="primary" plain @click="completeTask(task)">{{ task.claimStatus === 1 ? '已领取' : task.autoDetected && !task.canClaim ? '进行中' : '完成并领取' }}</el-button></div>
          </div>
        </div>
      </template>

      <template v-else-if="section === 'adminTasks'">
        <div class="section-head"><div><h2>任务发布</h2><p>新任务先保存为未发布，确认内容后再手动发布。</p><p>点击任务名称，可以修改、重置、永久下架该任务。</p></div><el-button type="primary" @click="openTaskDialog()">新增任务</el-button></div>
        <el-table :data="adminTasks" border stripe class="task-admin-table" table-layout="fixed">
          <el-table-column label="任务" width="150">
            <template #default="{ row }"><button type="button" class="task-title-link" @click="openTaskDetail(row)">{{ row.title }}</button></template>
          </el-table-column>
          <el-table-column label="任务类型" width="115"><template #default="{ row }">{{ taskTypeText(row.taskType) }}</template></el-table-column>
          <el-table-column prop="description" label="说明" min-width="140" />
          <el-table-column label="奖励" width="105"><template #default="{ row }">{{ rewardText(row) }}</template></el-table-column>
          <el-table-column prop="targetCount" label="目标数" width="65" align="center" />
          <el-table-column prop="participantCount" label="参与人数" width="76" align="center" />
          <el-table-column prop="completedCount" label="完成数" width="65" align="center" />
          <el-table-column label="状态" width="82" align="center"><template #default="{ row }"><el-tag :type="taskStatusType(row.status)">{{ taskStatusText(row.status) }}</el-tag></template></el-table-column>
          <el-table-column label="操作" width="108" align="center">
            <template #default="{ row }">
              <div class="task-actions">
                <button type="button" class="task-status-btn publish" :disabled="row.status === 1" @click="setTaskStatus(row, 1)">发布任务</button>
                <button type="button" class="task-status-btn terminate" :disabled="row.status !== 1" @click="setTaskStatus(row, 2)">终止任务</button>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="设置" width="104" align="center">
            <template #default="{ row }">
              <div class="task-settings">
                <button type="button" class="task-setting-btn edit" @click="openTaskDetail(row)">编辑</button>
                <button type="button" class="task-setting-btn remove" @click="deleteTask(row)">下架</button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </template>
    </main>

    <el-dialog v-model="rechargeVisible" title="钱包充值" width="420px">
      <el-radio-group v-model="rechargeAmount" class="amounts"><el-radio-button v-for="n in [50,100,200,500]" :key="n" :value="n">¥{{ n }}</el-radio-button></el-radio-group>
      <el-input-number v-model="rechargeAmount" :min="1" :max="5000" :precision="2" style="width:100%;margin-top:18px" />
      <div class="recharge-label">支付方式</div>
      <el-radio-group v-model="rechargePaymentMethod" class="recharge-methods">
        <el-radio value="WECHAT" border>💬 微信支付</el-radio>
        <el-radio value="ALIPAY" border>🔵 支付宝</el-radio>
      </el-radio-group>
      <template #footer><el-button @click="rechargeVisible=false">取消</el-button><el-button type="primary" :loading="recharging" @click="recharge">确认充值</el-button></template>
    </el-dialog>

    <el-dialog v-model="taskDialog" :title="editingTaskId ? '编辑优惠任务' : '新增优惠任务'" width="560px">
      <el-form :model="taskForm" label-width="90px">
        <el-form-item label="任务名称"><el-input v-model="taskForm.title" /></el-form-item>
        <el-form-item label="任务说明"><el-input v-model="taskForm.description" type="textarea" /></el-form-item>
        <el-form-item label="任务类型">
          <el-select v-model="taskForm.taskType" style="width:100%" @change="onTaskTypeChange">
            <el-option v-for="item in taskTypeOptions" :key="item.value" :label="item.label" :value="item.value" />
          </el-select>
        </el-form-item>
        <el-form-item label="开始日期"><el-date-picker v-model="taskForm.startDate" type="date" value-format="YYYY-MM-DD" style="width:100%" /></el-form-item>
        <el-form-item label="截止日期"><el-date-picker v-model="taskForm.endDate" type="date" value-format="YYYY-MM-DD" style="width:100%" /></el-form-item>
        <el-form-item label="奖励类型"><el-radio-group v-model="taskForm.rewardType"><el-radio value="CASH">满减券</el-radio><el-radio value="DISCOUNT">折扣券</el-radio></el-radio-group></el-form-item>
        <el-form-item v-if="taskForm.rewardType === 'CASH'" label="优惠金额"><el-input-number v-model="taskForm.rewardAmount" :min="1" :precision="2" /></el-form-item>
        <el-form-item v-else label="折扣率"><el-input-number v-model="taskForm.discountRate" :min="0.1" :max="0.99" :step="0.05" :precision="2" /><span class="hint">0.85 即八五折</span></el-form-item>
        <el-form-item label="使用门槛"><el-input-number v-model="taskForm.minAmount" :min="0" :precision="2" /></el-form-item>
        <el-form-item v-if="taskForm.taskType !== 'PROFILE_COMPLETE'" label="目标次数"><el-input-number v-model="taskForm.targetCount" :min="1" /></el-form-item>
        <el-form-item v-else label="完成条件"><span class="hint">姓名、邮箱、性别和年龄全部填写</span></el-form-item>
      </el-form>
      <template #footer><el-button @click="taskDialog=false">取消</el-button><el-button type="primary" @click="saveTask">{{ editingTaskId ? '保存修改' : '创建任务' }}</el-button></template>
    </el-dialog>

    <el-dialog v-model="taskDetailDialog" :title="selectedTask ? `任务详情：${selectedTask.title}` : '任务详情'" width="640px">
      <template v-if="selectedTask && !taskDetailEditing">
        <el-descriptions :column="2" border>
          <el-descriptions-item label="任务 ID">{{ selectedTask.id }}</el-descriptions-item>
          <el-descriptions-item label="任务类型">{{ taskTypeText(selectedTask.taskType) }}</el-descriptions-item>
          <el-descriptions-item label="任务名称" :span="2">{{ selectedTask.title }}</el-descriptions-item>
          <el-descriptions-item label="任务说明" :span="2">{{ selectedTask.description || '暂无说明' }}</el-descriptions-item>
          <el-descriptions-item label="奖励类型">{{ selectedTask.rewardType === 'DISCOUNT' ? '折扣券' : '满减券' }}</el-descriptions-item>
          <el-descriptions-item label="奖励内容">{{ rewardText(selectedTask) }}</el-descriptions-item>
          <el-descriptions-item label="优惠金额">{{ selectedTask.rewardType === 'CASH' ? '¥' + money(selectedTask.rewardAmount) : '--' }}</el-descriptions-item>
          <el-descriptions-item label="折扣率">{{ selectedTask.rewardType === 'DISCOUNT' ? (Number(selectedTask.discountRate || 0) * 10).toFixed(1) + ' 折' : '--' }}</el-descriptions-item>
          <el-descriptions-item label="使用门槛">¥{{ money(selectedTask.minAmount) }}</el-descriptions-item>
          <el-descriptions-item label="目标次数">{{ selectedTask.targetCount }}</el-descriptions-item>
          <el-descriptions-item label="开始日期">{{ selectedTask.startDate || '--' }}</el-descriptions-item>
          <el-descriptions-item label="截止日期">{{ selectedTask.endDate || '--' }}</el-descriptions-item>
          <el-descriptions-item label="参与人数">{{ selectedTask.participantCount ?? 0 }}</el-descriptions-item>
          <el-descriptions-item label="完成数">{{ selectedTask.completedCount ?? 0 }}</el-descriptions-item>
          <el-descriptions-item label="状态">{{ taskStatusText(selectedTask.status) }}</el-descriptions-item>
          <el-descriptions-item label="创建时间" :span="2">{{ selectedTask.createTime || '--' }}</el-descriptions-item>
        </el-descriptions>
      </template>
      <el-form v-else-if="selectedTask" :model="taskDetailForm" label-width="90px">
        <el-form-item label="任务名称"><el-input v-model="taskDetailForm.title" /></el-form-item>
        <el-form-item label="任务说明"><el-input v-model="taskDetailForm.description" type="textarea" /></el-form-item>
        <el-form-item label="任务类型">
          <el-select v-model="taskDetailForm.taskType" style="width:100%" @change="onTaskDetailTypeChange">
            <el-option v-for="item in taskTypeOptions" :key="item.value" :label="item.label" :value="item.value" />
          </el-select>
        </el-form-item>
        <el-form-item label="开始日期"><el-date-picker v-model="taskDetailForm.startDate" type="date" value-format="YYYY-MM-DD" style="width:100%" /></el-form-item>
        <el-form-item label="截止日期"><el-date-picker v-model="taskDetailForm.endDate" type="date" value-format="YYYY-MM-DD" style="width:100%" /></el-form-item>
        <el-form-item label="奖励类型"><el-radio-group v-model="taskDetailForm.rewardType"><el-radio value="CASH">满减券</el-radio><el-radio value="DISCOUNT">折扣券</el-radio></el-radio-group></el-form-item>
        <el-form-item v-if="taskDetailForm.rewardType === 'CASH'" label="优惠金额"><el-input-number v-model="taskDetailForm.rewardAmount" :min="1" :precision="2" /></el-form-item>
        <el-form-item v-else label="折扣率"><el-input-number v-model="taskDetailForm.discountRate" :min="0.1" :max="0.99" :step="0.05" :precision="2" /></el-form-item>
        <el-form-item label="使用门槛"><el-input-number v-model="taskDetailForm.minAmount" :min="0" :precision="2" /></el-form-item>
        <el-form-item v-if="taskDetailForm.taskType !== 'PROFILE_COMPLETE'" label="目标次数"><el-input-number v-model="taskDetailForm.targetCount" :min="1" /></el-form-item>
        <el-form-item v-else label="完成条件"><span class="hint">姓名、邮箱、性别和年龄全部填写</span></el-form-item>
      </el-form>
      <template #footer>
        <template v-if="taskDetailEditing">
          <el-button @click="cancelTaskDetailEdit">取消</el-button>
          <el-button type="primary" @click="saveTaskDetail">{{ resettingTask ? '确认重置' : '保存修改' }}</el-button>
        </template>
        <template v-else>
          <el-button type="danger" plain @click="deleteTask(selectedTask)">下架</el-button>
          <el-button @click="resetTaskDetail">重置</el-button>
          <el-button @click="taskDetailDialog = false">关闭</el-button>
          <el-button type="primary" @click="editTaskDetail">修改</el-button>
        </template>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { accountApi, adminApi } from '../api'
import { useUserStore } from '../stores/user'

const store = useUserStore()
const section = ref('profile')
const profile = reactive({})
const wallet = reactive({ balance: 0, points: 0, coupons: [], transactions: [] })
const transactionPage = ref(1)
const transactionPageSize = 10
const tasks = ref([])
const adminTasks = ref([])
const saving = ref(false)
const uploadingAvatar = ref(false)
const rechargeVisible = ref(false)
const recharging = ref(false)
const rechargeAmount = ref(100)
const rechargePaymentMethod = ref('WECHAT')
const taskDialog = ref(false)
const editingTaskId = ref(null)
const taskDetailDialog = ref(false)
const taskDetailEditing = ref(false)
const resettingTask = ref(false)
const selectedTask = ref(null)
const taskDetailForm = reactive({ title: '', description: '', taskType: 'WATCH_COUNT', rewardType: 'CASH', rewardAmount: 10, discountRate: 0.85, minAmount: 30, targetCount: 1, startDate: '', endDate: '' })
const taskTypeOptions = [
  { value: 'PROFILE_COMPLETE', label: '完善个人资料' },
  { value: 'WATCH_COUNT', label: '观影次数' },
  { value: 'PURCHASE_COUNT', label: '购票次数' },
  { value: 'REVIEW_COUNT', label: '评论次数' }
]
const taskForm = reactive({ title: '', description: '', taskType: 'WATCH_COUNT', rewardType: 'CASH', rewardAmount: 10, discountRate: 0.85, minAmount: 30, targetCount: 1, startDate: '', endDate: '' })
const initial = computed(() => String(profile.realName || profile.username || '用').slice(0, 1))
const usableCoupons = computed(() => {
  const today = new Date(); today.setHours(0, 0, 0, 0)
  return (wallet.coupons || []).filter(coupon => {
    if (Number(coupon.status) !== 0) return false
    if (!coupon.expireTime) return true
    return new Date(`${coupon.expireTime}T00:00:00`).getTime() >= today.getTime()
  })
})
const money = value => Number(value || 0).toFixed(2)
const rewardText = task => task.rewardType === 'DISCOUNT' ? (Number(task.discountRate) * 10 + '折券') : ('¥' + money(task.rewardAmount) + ' 满减券')
const taskStatusText = status => ({ 0: '未发布', 1: '发布中', 2: '终止中' }[status] || '未知')
const taskStatusType = status => ({ 0: 'info', 1: 'success', 2: 'danger' }[status] || 'info')
const taskTypeText = type => taskTypeOptions.find(item => item.value === type)?.label || '未知类型'

async function loadProfile() {
  const { data } = await accountApi.profile()
  Object.assign(profile, data.data || {})
  if (data.data) store.updateUser(data.data)
}
async function loadWallet(page = 1) {
  transactionPage.value = page
  const { data } = await accountApi.wallet(page, transactionPageSize)
  Object.assign(wallet, data.data || {})
}
async function loadTasks() { const { data } = await accountApi.tasks(); tasks.value = data.data || [] }
async function openTasks() {
  section.value = 'tasks'
  await loadTasks()
}
async function loadAdminTasks() { const { data } = await adminApi.tasks(); adminTasks.value = data.data || [] }
async function saveProfile() {
  saving.value = true
  try {
    const { data } = await accountApi.updateProfile(profile)
    if (data.code !== 200) return ElMessage.error(data.message)
    Object.assign(profile, data.data); store.updateUser(data.data); ElMessage.success('个人资料已保存')
  } finally { saving.value = false }
}
function beforeAvatarUpload(file) {
  const allowed = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'].includes(file.type)
  if (!allowed) { ElMessage.error('请选择 JPG、PNG、GIF 或 WebP 图片'); return false }
  if (file.size > 5 * 1024 * 1024) { ElMessage.error('头像图片不能超过 5MB'); return false }
  return true
}
async function uploadAvatar(options) {
  uploadingAvatar.value = true
  try {
    const uploaded = await accountApi.uploadAvatar(options.file)
    if (uploaded.data.code !== 200) throw new Error(uploaded.data.message)
    profile.avatarUrl = uploaded.data.data.url
    const saved = await accountApi.updateProfile(profile)
    if (saved.data.code !== 200) throw new Error(saved.data.message)
    Object.assign(profile, saved.data.data)
    store.updateUser(saved.data.data)
    options.onSuccess?.(uploaded.data)
    ElMessage.success('头像上传成功')
  } catch (error) {
    options.onError?.(error)
    ElMessage.error(error.response?.data?.message || error.message || '头像上传失败')
  } finally { uploadingAvatar.value = false }
}
async function removeAvatar() {
  await accountApi.removeAvatar()
  profile.avatarUrl = null
  const saved = await accountApi.updateProfile(profile)
  if (saved.data.code !== 200) return ElMessage.error(saved.data.message)
  Object.assign(profile, saved.data.data)
  store.updateUser(saved.data.data)
  ElMessage.success('头像已移除')
}
async function recharge() {
  recharging.value = true
  try {
    const { data } = await accountApi.recharge(rechargeAmount.value, rechargePaymentMethod.value)
    if (data.code !== 200) return ElMessage.error(data.message)
    store.updateUser(data.data); await loadWallet(); rechargeVisible.value = false
    ElMessage.success('充值 ¥' + money(rechargeAmount.value) + ' 成功')
  } finally { recharging.value = false }
}
async function completeTask(task) {
  const { data } = await accountApi.completeTask(task.id)
  if (data.code !== 200) return ElMessage.error(data.message)
  ElMessage.success('已领取「' + data.data.name + '」'); await Promise.all([loadTasks(), loadWallet()])
}
function openTaskDialog(task) {
  editingTaskId.value = task?.id || null
  Object.assign(taskForm, task ? {
    title: task.title, description: task.description, taskType: task.taskType || 'WATCH_COUNT', rewardType: task.rewardType,
    rewardAmount: Number(task.rewardAmount || 0), discountRate: Number(task.discountRate || 0.85),
    minAmount: Number(task.minAmount || 0), targetCount: Number(task.targetCount || 1),
    startDate: task.startDate || '', endDate: task.endDate || ''
  } : { title: '', description: '', taskType: 'WATCH_COUNT', rewardType: 'CASH', rewardAmount: 10, discountRate: 0.85, minAmount: 30, targetCount: 1, startDate: todayInput(), endDate: dateAfter(todayInput(), 30) })
  taskDialog.value = true
}
function todayInput() {
  const date = new Date()
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}
function dateAfter(value, days) {
  const date = new Date(`${value}T00:00:00`)
  date.setDate(date.getDate() + days)
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}
function onTaskTypeChange(type) {
  if (type === 'PROFILE_COMPLETE') taskForm.targetCount = 1
}
function taskFormFrom(task) {
  return {
    title: task?.title || '', description: task?.description || '', taskType: task?.taskType || 'WATCH_COUNT',
    rewardType: task?.rewardType || 'CASH', rewardAmount: Number(task?.rewardAmount || 0),
    discountRate: Number(task?.discountRate || 0.85), minAmount: Number(task?.minAmount || 0),
    targetCount: Number(task?.targetCount || 1), startDate: task?.startDate || '', endDate: task?.endDate || ''
  }
}
function openTaskDetail(task) {
  selectedTask.value = { ...task }
  taskDetailEditing.value = false
  resettingTask.value = false
  taskDetailDialog.value = true
}
function editTaskDetail() {
  Object.assign(taskDetailForm, taskFormFrom(selectedTask.value))
  resettingTask.value = false
  taskDetailEditing.value = true
}
function cancelTaskDetailEdit() {
  taskDetailEditing.value = false
  resettingTask.value = false
}
async function resetTaskDetail() {
  if (selectedTask.value.status === 1) {
    await ElMessageBox.alert('该任务尚在发布，不可重置，请先终止。', '无法重置任务', {
      confirmButtonText: '知道了',
      type: 'warning'
    })
    return
  }
  try {
    await ElMessageBox.confirm(
      '重置会清空该任务的所有用户进度与领取记录；已发放到钱包的优惠券会保留。请重新设置起止日期后保存。',
      '重置任务',
      { confirmButtonText: '继续重置', type: 'warning' }
    )
    Object.assign(taskDetailForm, taskFormFrom(selectedTask.value), { startDate: '', endDate: '' })
    resettingTask.value = true
    taskDetailEditing.value = true
  } catch (e) { if (e !== 'cancel' && e !== 'close') ElMessage.error(e.response?.data?.message || '重置任务失败') }
}
function onTaskDetailTypeChange(type) {
  if (type === 'PROFILE_COMPLETE') taskDetailForm.targetCount = 1
}
async function saveTaskDetail() {
  if (!String(taskDetailForm.title || '').trim()) return ElMessage.warning('请填写任务名称')
  if (!taskDetailForm.taskType) return ElMessage.warning('请选择任务类型')
  if (!taskDetailForm.startDate || !taskDetailForm.endDate) return ElMessage.warning('请选择任务开始日期和截止日期')
  if (taskDetailForm.endDate < taskDetailForm.startDate) return ElMessage.warning('截止日期不能早于开始日期')
  const { data } = resettingTask.value
    ? await adminApi.resetTask(selectedTask.value.id, { ...taskDetailForm })
    : await adminApi.updateTask(selectedTask.value.id, { ...taskDetailForm })
  if (data.code !== 200) return ElMessage.error(data.message)
  await loadAdminTasks()
  selectedTask.value = { ...adminTasks.value.find(item => Number(item.id) === Number(selectedTask.value.id)) }
  taskDetailEditing.value = false
  const message = resettingTask.value ? '任务已重置为未发布，请确认后重新发布' : '任务修改成功'
  resettingTask.value = false
  ElMessage.success(message)
}
async function saveTask() {
  if (!taskForm.taskType) return ElMessage.warning('请选择任务类型')
  if (!taskForm.startDate || !taskForm.endDate) return ElMessage.warning('请选择任务开始日期和截止日期')
  if (taskForm.endDate < taskForm.startDate) return ElMessage.warning('截止日期不能早于开始日期')
  const request = editingTaskId.value ? adminApi.updateTask(editingTaskId.value, { ...taskForm }) : adminApi.createTask({ ...taskForm })
  const { data } = await request
  if (data.code !== 200) return ElMessage.error(data.message)
  taskDialog.value = false
  ElMessage.success(editingTaskId.value ? '任务修改成功' : '任务已创建，当前为未发布状态')
  loadAdminTasks()
}
async function setTaskStatus(task, nextStatus) {
  if (task.status === nextStatus) return
  await ElMessageBox.confirm(nextStatus === 2 ? '终止后，普通用户将不能再看到或领取该任务，确认终止？' : '确认发布该任务？', nextStatus === 2 ? '终止任务' : '发布任务')
  const { data } = await adminApi.setTaskStatus(task.id, nextStatus)
  if (data.code !== 200) return ElMessage.error(data.message)
  ElMessage.success(nextStatus === 2 ? '任务已终止' : '任务已发布')
  loadAdminTasks()
}
async function deleteTask(task) {
  await ElMessageBox.confirm('下架将永久删除任务和用户任务进度，且无法恢复；已经发放到钱包的优惠券会保留。确认下架？', '永久下架', { confirmButtonText: '确认下架', type: 'warning' })
  const { data } = await adminApi.deleteTask(task.id)
  if (data.code !== 200) return ElMessage.error(data.message)
  if (selectedTask.value && Number(selectedTask.value.id) === Number(task.id)) taskDetailDialog.value = false
  ElMessage.success('任务已永久下架')
  await loadAdminTasks()
}
onMounted(async () => {
  await loadProfile()
  if (store.isAdmin) await loadAdminTasks()
  else {
    await Promise.all([loadWallet(), loadTasks()])
  }
})
</script>

<style scoped>
.center-shell { display:grid; grid-template-columns:200px minmax(0,1fr); gap:14px; align-items:start; width:100%; max-width:1160px; margin:0 auto; }
.side-card,.content-card { background:#fff; border-radius:14px; box-shadow:0 4px 18px rgba(31,45,61,.08); }
.side-card { padding:22px 14px; position:sticky; top:80px; }.identity { display:flex; flex-direction:column; align-items:center; gap:7px; padding-bottom:20px; border-bottom:1px solid #eee; margin-bottom:12px; }
.identity strong { font-size:18px; }.identity span { color:#909399; font-size:13px; }
.avatar-uploader{display:inline-block}.avatar-upload-box{position:relative;width:92px;height:92px;border:1px dashed #c0c4cc;border-radius:50%;display:flex;align-items:center;justify-content:center;overflow:hidden;cursor:pointer;background:#f7f8fa}.avatar-placeholder{display:flex;flex-direction:column;align-items:center;color:#909399;font-size:26px}.avatar-placeholder small{font-size:12px}.avatar-mask{position:absolute;inset:auto 0 0;background:rgba(0,0,0,.55);color:#fff;font-size:12px;padding:5px 0;text-align:center;opacity:0;transition:.2s}.avatar-upload-box:hover .avatar-mask{opacity:1}.remove-avatar{margin-left:12px}.upload-tip{margin-left:14px;color:#909399;font-size:12px}
.side-card button { width:100%; border:0; background:transparent; text-align:left; padding:13px 18px; border-radius:9px; cursor:pointer; color:#606266; font-size:15px; margin:3px 0; }
.side-card button:hover,.side-card button.active { background:#fff1f1; color:#e83030; font-weight:600; }
.content-card { min-height:590px; padding:24px 20px; }.section-head { display:flex; align-items:center; justify-content:space-between; gap:20px; margin-bottom:26px; }
.section-head h2 { color:#303133; margin-bottom:7px; }.section-head p { color:#909399; font-size:14px; }.form-grid { display:grid; grid-template-columns:1fr 1fr; gap:0 24px; }.profile-form { max-width:820px; }
.balance-card { color:white; padding:24px 28px; width:340px; border-radius:14px; background:linear-gradient(135deg,#252f3f,#e43d3d); display:flex; flex-direction:column; box-shadow:0 10px 25px rgba(228,61,61,.22); }
.balance-card span{opacity:.8}.balance-card strong{font-size:38px;margin:8px 0}.balance-card small{opacity:.8}.sub-title { margin:28px 0 14px; font-size:17px; }
.coupon-grid { display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:14px; }.coupon-grid :deep(.el-empty) { grid-column:1 / -1; justify-self:center; width:100%; }.coupon { display:flex; gap:16px; align-items:center; border:1px solid #ffd1d1; border-left:5px solid #f03d3d; padding:15px; border-radius:9px; background:#fffafa; }
.coupon-value { color:#e83030; font-size:25px; font-weight:700; min-width:72px; text-align:center; }.coupon p,.coupon small { color:#909399; margin-top:5px; font-size:12px; }
.income{color:#67c23a;font-weight:600}.expense{color:#f56c6c;font-weight:600}.wallet-pager{display:flex;justify-content:flex-end;margin-top:14px}.task-list{display:flex;flex-direction:column;gap:14px}.task-card{display:grid;grid-template-columns:58px 1fr 150px;align-items:center;gap:16px;border:1px solid #ebeef5;border-radius:12px;padding:18px}
.task-icon{width:52px;height:52px;display:grid;place-items:center;background:#fff1e8;border-radius:50%;font-size:25px}.task-main p{color:#909399;margin:6px 0 12px;font-size:13px}.task-reward{display:flex;flex-direction:column;gap:10px;text-align:center;color:#e83030}.amounts{display:flex}.recharge-label{margin:20px 0 10px;color:#606266;font-size:14px}.recharge-methods{display:flex;gap:10px}.recharge-methods .el-radio{margin-right:0;flex:1}.hint{margin-left:10px;color:#909399;font-size:12px}
.task-admin-table{width:100%}.task-admin-table :deep(.el-table__body-wrapper),.task-admin-table :deep(.el-scrollbar__wrap){overflow-x:hidden!important}.task-admin-table :deep(.el-scrollbar__bar.is-horizontal){display:none!important}.task-admin-table :deep(.cell){padding-left:7px;padding-right:7px;white-space:normal;word-break:break-word;line-height:1.45}.task-admin-table :deep(th .cell){white-space:normal;word-break:keep-all;text-align:center}.task-actions{display:flex;flex-direction:column;align-items:center;gap:7px}.task-status-btn{width:82px;height:28px;border-radius:6px;font-family:inherit;font-size:13px;line-height:26px;cursor:pointer;transition:all .2s}.task-status-btn.publish{color:#67c23a;background:#f0f9eb;border:1px solid #d1edc4}.task-status-btn.publish:hover:not(:disabled){background:#67c23a;border-color:#67c23a;color:#fff}.task-status-btn.terminate{color:#f56c6c;background:#fef0f0;border:1px solid #fbc4c4}.task-status-btn.terminate:hover:not(:disabled){background:#f56c6c;border-color:#fbc4c4;color:#fff}.task-status-btn:disabled{cursor:not-allowed;opacity:.42;filter:grayscale(.18)}
.task-settings{display:flex;flex-direction:column;align-items:center;gap:7px}.task-setting-btn{width:74px;height:28px;border-radius:6px;font-family:inherit;font-size:13px;cursor:pointer;transition:all .2s}.task-setting-btn.edit{color:#409eff;background:#ecf5ff;border:1px solid #b3d8ff}.task-setting-btn.edit:hover{color:#fff;background:#409eff;border-color:#409eff}.task-setting-btn.remove{color:#e6a23c;background:#fdf6ec;border:1px solid #f5dab1}.task-setting-btn.remove:hover{color:#fff;background:#e6a23c;border-color:#e6a23c}
.task-title-link{padding:0;border:0;background:transparent;color:#409eff;font:inherit;cursor:pointer;text-align:left}.task-title-link:hover{color:#f56c6c;text-decoration:underline}
@media(max-width:800px){.center-shell{grid-template-columns:1fr}.side-card{position:static}.form-grid,.coupon-grid{grid-template-columns:1fr}.task-card{grid-template-columns:48px 1fr}.task-reward{grid-column:2}}
</style>
