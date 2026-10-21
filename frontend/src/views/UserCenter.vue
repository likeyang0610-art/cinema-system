<template>
  <div class="center-shell">
    <aside class="side-card">
      <div class="identity">
        <el-avatar :size="72" :src="profile.avatarUrl || ''">{{ initial }}</el-avatar>
        <strong>{{ profile.realName || profile.username }}</strong>
        <span>{{ store.isAdmin ? '系统管理员' : '影院会员' }}</span>
      </div>
      <button :class="{ active: section === 'profile' }" @click="section = 'profile'">👤 个人资料</button>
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

    </main>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { accountApi } from '../api'
import { useUserStore } from '../stores/user'
const store = useUserStore()
const section = ref('profile')
const profile = reactive({})
const saving = ref(false)
const uploadingAvatar = ref(false)
const initial = computed(() => String(profile.realName || profile.username || '用').slice(0, 1))
async function loadProfile() {
  const { data } = await accountApi.profile()
  Object.assign(profile, data.data || {})
  if (data.data) store.updateUser(data.data)
}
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
onMounted(loadProfile)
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
