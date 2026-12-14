import { useCallback, useEffect, useState } from 'react'
import { fetchSolutions, SolutionsError, type Solution } from './solutions'
import { Markdown } from './Markdown'
import LoginGate from './components/LoginGate'
import './App.css'

function SolutionCard({ solution, onOpen }: { solution: Solution; onOpen: () => void }) {
  return (
    <article className="card">
      <button
        type="button"
        className="cardButton"
        aria-label={`查看 ${solution.title}`}
        onClick={onOpen}
      >
        <span className="cardTitle">{solution.title}</span>
        <span className="description">{solution.description}</span>
        <span className="cardMore">查看详情 ›</span>
      </button>
    </article>
  )
}

function SolutionDetail({ solution, onBack }: { solution: Solution; onBack: () => void }) {
  return (
    <section className="detail" aria-label="方案详情">
      <button type="button" className="backButton" onClick={onBack}>
        ‹ 返回
      </button>
      <article className="detailBody">
        <h2>{solution.title}</h2>
        <p className="description">{solution.description}</p>
        <div className="content">
          <Markdown text={solution.content} />
        </div>
      </article>
    </section>
  )
}

type LoadState =
  | { status: 'loading' }
  | { status: 'ready'; list: Solution[] }
  | { status: 'error'; message: string }

/** 清单区：进来自动取一次；失败照实显示原因并可重取；点卡片进详情。 */
function SolutionList() {
  const [state, setState] = useState<LoadState>({ status: 'loading' })
  const [nonce, setNonce] = useState(0)
  const [selected, setSelected] = useState<Solution | null>(null)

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

  if (selected) {
    return <SolutionDetail solution={selected} onBack={() => setSelected(null)} />
  }

  const solutions = state.list

  return (
    <div className="grid">
      {solutions.map((solution) => (
        <SolutionCard
          key={solution.id}
          solution={solution}
          onOpen={() => setSelected(solution)}
        />
      ))}
    </div>
  )
}

type Tab = 'solutions' | 'me'

/** 方案页：公开只读，不需要登录。 */
function SolutionsPage() {
  return (
    <>
      <header className="hero">
        <h1>量潮咨询 · 解决方案清单</h1>
        <p>
          在研发中的咨询方案；每张卡片给出标题、描述与 Markdown 正文，方法本体在各域
          handbook。
        </p>
      </header>
      <SolutionList />
    </>
  )
}

/** 我的页：登录后查看账号。 */
function MePage() {
  return (
    <section className="mePage">
      <header className="hero">
        <h1>我的</h1>
        <p>查看当前登录的账号。</p>
      </header>
      <LoginGate />
    </section>
  )
}

export default function App() {
  const [tab, setTab] = useState<Tab>('solutions')

  return (
    <div className="app">
      <main className="page">{tab === 'solutions' ? <SolutionsPage /> : <MePage />}</main>

      <nav className="tabBar" aria-label="底部导航">
        <button
          type="button"
          className={tab === 'solutions' ? 'tab tabActive' : 'tab'}
          aria-current={tab === 'solutions' ? 'page' : undefined}
          onClick={() => setTab('solutions')}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <path d="M5 4.5h14A1.5 1.5 0 0 1 20.5 6v12a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V6A1.5 1.5 0 0 1 5 4.5Z" />
            <path d="M7.5 9h9M7.5 12.5h9M7.5 16h5.5" />
          </svg>
          <span>方案</span>
        </button>
        <button
          type="button"
          className={tab === 'me' ? 'tab tabActive' : 'tab'}
          aria-current={tab === 'me' ? 'page' : undefined}
          onClick={() => setTab('me')}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <path d="M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z" />
            <path d="M4.5 20a7.5 7.5 0 0 1 15 0" />
          </svg>
          <span>我的</span>
        </button>
      </nav>
    </div>
  )
}
