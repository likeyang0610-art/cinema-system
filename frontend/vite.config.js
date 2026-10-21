import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  server: {
    // 允许同一局域网中的其他设备访问前端开发服务器
    host: '0.0.0.0',
    port: 5173,
    watch: {
      // Poster assets are large and numerous. Polling avoids Windows EBUSY
      // watcher failures when another process briefly holds an image file.
      usePolling: true,
      interval: 1000,
      ignored: ['**/public/posters/**']
    },
    proxy: {
      '/api': {
        target: 'http://127.0.0.1:8080',
        changeOrigin: true
      }
    }
  }
})
