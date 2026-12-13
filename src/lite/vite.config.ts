import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// 打正式包必须给两处基址：数据面与身份云。
// 线上产物带着空地址发出去，页面只会整页报错；在构建这一层拦住，不等用户在浏览器里发现。
function requireBaseUrls() {
  return {
    name: 'require-base-urls',
    apply: 'build' as const,
    configResolved(config: { mode: string }) {
      for (const key of ['QTCLOUD_CONSULT_PROVIDER_URL', 'QTCLOUD_AUTH_BASE_URL']) {
        const value = process.env[key]
        if (!value || value.trim() === '') {
          throw new Error(
            `缺 ${key}：正式构建必须给基址（数据面如 https://api.quanttide.com/qtcloud-consult，` +
              `身份云如 https://api.quanttide.com/qtcloud-auth）。当前 mode=${config.mode}`,
          )
        }
      }
    },
  }
}

// 环境变量不带 VITE_ 前缀（仓库约定）：构建期把进程环境映射进 import.meta.env。
// 缺省与未设同义，源码侧据此报错，不静默退回本地地址。
function injectEnv() {
  return {
    name: 'inject-env',
    config() {
      return {
        define: {
          'import.meta.env.QTCLOUD_CONSULT_PROVIDER_URL': JSON.stringify(
            process.env.QTCLOUD_CONSULT_PROVIDER_URL ?? '',
          ),
          'import.meta.env.QTCLOUD_AUTH_BASE_URL': JSON.stringify(
            process.env.QTCLOUD_AUTH_BASE_URL ?? '',
          ),
        },
      }
    },
  }
}

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), requireBaseUrls(), injectEnv()],
})
