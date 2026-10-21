<template>
  <div class="auth-wrap">
    <el-card class="auth-card">
      <h2>🎬 用户注册</h2>
      <el-form @submit.prevent>
        <el-form-item><el-input v-model="form.username" placeholder="用户名" size="large" /></el-form-item>
        <el-form-item><el-input v-model="form.password" type="password" placeholder="密码" size="large" show-password /></el-form-item>
        <el-form-item><el-input v-model="form.realName" placeholder="姓名（可选）" size="large" /></el-form-item>
        <el-form-item><el-input v-model="form.phone" placeholder="手机号（可选）" size="large" /></el-form-item>
        <el-form-item><el-input v-model="form.email" placeholder="邮箱（可选）" size="large" /></el-form-item>
        <el-button type="primary" size="large" style="width:100%" :loading="loading" @click="doRegister">注 册</el-button>
        <div class="tip">已有账号？<el-link type="primary" @click="$router.push('/login')">去登录</el-link></div>
      </el-form>
    </el-card>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { authApi } from '../api'

const router = useRouter()
const form = ref({ username: '', password: '', realName: '', phone: '', email: '' })
const loading = ref(false)

async function doRegister() {
  if (!form.value.username || !form.value.password) return ElMessage.warning('请输入用户名和密码')
  loading.value = true
  try {
    const { data } = await authApi.register(form.value)
    if (data.code === 200) {
      ElMessage.success('注册成功，请登录')
      router.push('/login')
    } else {
      ElMessage.error(data.message)
    }
  } catch (e) {
    ElMessage.error(e.response?.data?.message || '注册失败')
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.auth-wrap { display: flex; justify-content: center; padding-top: 8vh; }
.auth-card { width: 400px; padding: 10px 20px; }
h2 { text-align: center; margin-bottom: 16px; }
.tip { margin-top: 12px; text-align: center; font-size: 13px; color: #666; }
</style>