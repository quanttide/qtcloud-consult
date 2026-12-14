import { example, layers, LITE_URL, usage } from '../content'

// 首页：一句话定位（咨询方案摆在一个清单上）+ 清单三层 + 一个具体场景
function Home() {
  return (
    <>
      <section className="hero">
        <p className="eyebrow">量潮咨询云</p>
        <h1>咨询方案，摆在一个清单上</h1>
        <p className="lead">
          每个方向下摆着正在孵化的方案：标题、描述，和一份能照着走的正文。遇到问题先翻清单——能直接用就直接用，用过的新经验接着改回去。
        </p>
        <div className="hero-actions">
          <a
            className="btn-primary"
            href={LITE_URL}
            target="_blank"
            rel="noreferrer"
          >
            打开方案清单
          </a>
          <a className="btn-ghost" href="#layers">
            清单怎么摆
          </a>
        </div>
      </section>

      <section className="layers" id="layers" aria-labelledby="layers-title">
        <h2 id="layers-title">清单怎么摆</h2>
        <ul className="layer-list">
          {layers.map((layer) => (
            <li key={layer.name}>
              <h3>{layer.name}</h3>
              <p>{layer.note}</p>
            </li>
          ))}
        </ul>
        <p className="section-note">{example}</p>
        <p className="section-note">{usage}</p>
      </section>
    </>
  )
}

export default Home
