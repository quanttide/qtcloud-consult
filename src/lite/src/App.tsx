import { useCallback, useEffect, useState } from 'react'
import { fetchSolutions, SolutionsError, type Solution } from './solutions'
import { Markdown } from './Markdown'
import LoginGate from './components/LoginGate'
import './App.css'

function SolutionCard({ solution }: { solution: Solution }) {
  return (
    <article className="card">
      <h2>{solution.title}</h2>
      <p className="description">{solution.description}</p>
      <div className="content">
        <Markdown text={solution.content} />
      </div>
    </article>
  )
}

type LoadState =
  | { status: 'loading' }
  | { status: 'ready'; list: Solution[] }
  | { status: 'error'; message: string }

/** 清单区：登录后才挂载，进来自动取一次；失败照实显示原因并可重取。 */
function SolutionList() {
  const [state, setState] = useState<LoadState>({ status: 'loading' })
  const [nonce, setNonce] = useState(0)

  // 重取时在事件里置回加载态，effect 里只发起请求，避免同步 setState
  const reload = useCallback(() => {
    setState({ status: 'loading' })
    setNonce((n) => n + 1)
  }, [])

  useEffect(() => {
    const controller = new AbortController()
    void fetchSolutions(controller.signal).then(
      (list) => {
        if (controller.signal.aborted) return
        setState({ status: 'ready', list })
      },
      (err: unknown) => {
        if (controller.signal.aborted) return
        const message = err instanceof SolutionsError ? err.message : `取清单失败：${String(err)}`
        setState({ status: 'error', message })
      },
    )
    return () => controller.abort()
  }, [nonce])

  if (state.status === 'error') {
    return (
      <section className="listError" role="alert">
        <p>{state.message}</p>
        <button type="button" onClick={reload}>
          重取
        </button>
      </section>
    )
  }

  if (state.status === 'loading') {
    return <p className="listLoading">清单加载中…</p>
  }

  if (state.list.length === 0) {
    return <p className="listEmpty">数据面上还没有方案。</p>
  }

  const solutions = state.list

  return (
    <div className="grid">
      {solutions.map((solution) => (
        <SolutionCard key={solution.id} solution={solution} />
      ))}
    </div>
  )
}

export default function App() {
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮咨询 · 解决方案清单</h1>
        <p>
          在研发中的咨询方案；每张卡片给出标题、描述与 Markdown 正文，方法本体在各域
          handbook。
        </p>
      </header>

      <LoginGate>
        <SolutionList />
      </LoginGate>
    </main>
  )
}
