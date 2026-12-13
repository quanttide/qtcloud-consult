import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { AuthClient } from 'quanttide-auth'
import { AuthProvider } from 'react-quanttide-auth'
import './index.css'
import App from './App'

// 身份云地址由构建期注入，显式传给客户端：不依赖包内对 VITE_ 前缀变量的默认读取。
const authBaseUrl = import.meta.env.QTCLOUD_AUTH_BASE_URL?.trim()
const client = authBaseUrl ? new AuthClient({ baseUrl: authBaseUrl }) : undefined

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <AuthProvider client={client}>
      <App />
    </AuthProvider>
  </StrictMode>,
)
