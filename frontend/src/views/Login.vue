<template>
  <div class="auth-wrap">
    <el-card class="auth-card">
      <h2>{{ role === 'admin' ? '🛡️ 管理员登录' : '🎬 用户登录' }}</h2>
      <div class="role-switch">
        <el-radio-group v-model="role">
          <el-radio-button value="user">用户登录</el-radio-button>
          <el-radio-button value="admin">管理员登录</el-radio-button>
        </el-radio-group>
      </div>
      <el-form @submit.prevent="doLogin" @keydown.enter.prevent="doLogin">
        <el-form-item>
          <el-input v-model="form.username" :placeholder="role === 'admin' ? '管理员用户名' : '用户名'" size="large" />
        </el-form-item>
        <el-form-item>
          <el-input v-model="form.password" type="password" placeholder="密码" size="large" show-password />
        </el-form-item>
        <!--
          Element Plus 的 el-form 不一定会把 native submit 事件可靠地转发出来，
          尤其是在自定义组件包裹输入框和按钮时。显式绑定 click，确保鼠标点击
          登录按钮一定会进入同一套登录流程；native-type 保留以兼容回车提交。
        -->
        <el-button type="primary" native-type="submit" size="large" style="width:100%" :loading="loading" @click="doLogin">登 录</el-button>
        <div v-if="role === 'user'" class="tip reg-tip"><span>还没有账号？</span><el-link type="primary" @click="$router.push('/register')">去注册</el-link></div>
        <div class="tip demo">演示账号：用户 u001 / 123456 ｜ 管理员 admin / admin123</div>
      </el-form>
    </el-card>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { authApi } from '../api'
import { useUserStore } from '../stores/user'

const router = useRouter()
const route = useRoute()
const store = useUserStore()
const role = ref(route.query.role === 'admin' ? 'admin' : 'user')
const form = ref({ username: '', password: '' })
const loading = ref(false)

async function doLogin() {
  if (loading.value) return
  if (!form.value.username || !form.value.password) return ElMessage.warning('请输入用户名和密码')
  loading.value = true
  try {
    const { data } = await authApi.login({ ...form.value, role: role.value })
    if (data.code === 200) {
      store.setLogin(data.data.token, data.data.user)
      ElMessage.success({ message: role.value === 'admin' ? '管理员登录成功' : '登录成功', duration: 2000 })
      const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : null
      router.push(redirect || (role.value === 'admin' ? '/admin' : '/'))
    } else {
      ElMessage.error(data.message)
    }
  } catch (e) {
    ElMessage.error(e.response?.data?.message || '登录失败')
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.auth-wrap { display: flex; justify-content: center; padding-top: 8vh; }
.auth-card { width: 380px; padding: 10px 20px; }
h2 { text-align: center; margin-bottom: 14px; }
.role-switch { display: flex; justify-content: center; margin-bottom: 16px; }
.tip { margin-top: 12px; text-align: center; font-size: 13px; color: #666; }
.reg-tip { display: flex; justify-content: center; align-items: center; gap: 4px; }
.tip.demo { color: #999; }
</style>
