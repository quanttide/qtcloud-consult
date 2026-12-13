import { solutions, type Solution } from './solutions'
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
        <div className="grid">
          {solutions.map((solution) => (
            <SolutionCard key={`${solution.name}/${solution.title}`} solution={solution} />
          ))}
        </div>
      </LoginGate>
    </main>
  )
}
