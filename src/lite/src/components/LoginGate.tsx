// 登录门：清单要登录才出。
//
// 未登录只给登录卡，不漏半屏内容；登录成功后由 AuthProvider 把 token 落到本地，
// 组件重渲染才把 children 放出来。失败照实说，不吞成"请重试"。
import { useState, type FormEvent, type ReactNode } from 'react'
import { useAuth } from 'react-quanttide-auth'

export default function LoginGate({ children }: { children: ReactNode }) {
  const { token, info, login, logout } = useAuth()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  if (token) {
    return (
      <>
        <div className="accountBar">
          <span className="accountName">已登录：{info?.nickname || info?.username || '…'}</span>
          <button type="button" className="accountLogout" onClick={logout}>
            退出
          </button>
        </div>
        {children}
      </>
    )
  }

  const submit = (event: FormEvent) => {
    event.preventDefault()
    setBusy(true)
    setError(null)
    void login(username.trim(), password).then(
      () => {
        setPassword('')
        setBusy(false)
      },
      (err: unknown) => {
        setError(err instanceof Error ? err.message : '登录失败')
        setBusy(false)
      },
    )
  }

  return (
    <section className="loginGate" aria-label="登录">
      <h2>登录后查看清单</h2>
      <p className="loginHint">清单放在数据面上，登录后按你的账号给。</p>
      <form className="loginForm" onSubmit={submit}>
        <label>
          用户名
          <input
            value={username}
            onChange={(event) => setUsername(event.target.value)}
            autoComplete="username"
            required
          />
        </label>
        <label>
          密码
          <input
            type="password"
            value={password}
            onChange={(event) => setPassword(event.target.value)}
            autoComplete="current-password"
            required
          />
        </label>
        {error ? (
          <p className="loginError" role="alert">
            {error}
          </p>
        ) : null}
        <button type="submit" disabled={busy}>
          {busy ? '登录中…' : '登录'}
        </button>
      </form>
    </section>
  )
}
