import { layers, layersNote, LITE_URL } from '../content'

// 首页：一句话定位（解决方案的孵化容器）+ 清单三层 + Lite 入口
function Home() {
  return (
    <>
      <section className="hero">
        <p className="eyebrow">量潮咨询云</p>
        <h1>解决方案的孵化容器</h1>
        <p className="lead">
          方案在咨询实践中逐步形成：正在孵化的方案摆在一处，需要时检索得到，用过的新经验还能接着改回去。
        </p>
        <div className="hero-actions">
          <a
            className="btn-primary"
            href={LITE_URL}
            target="_blank"
            rel="noreferrer"
          >
            看方案清单
          </a>
          <a className="btn-ghost" href="#layers">
            看清单结构
          </a>
        </div>
      </section>

      <section className="layers" id="layers" aria-labelledby="layers-title">
        <h2 id="layers-title">清单三层</h2>
        <p className="layer-line">
          {layers.map((layer, index) => (
            <span key={layer}>
              {index > 0 && <span className="layer-arrow">→</span>}
              {layer}
            </span>
          ))}
        </p>
        <p className="section-note">{layersNote}</p>
      </section>
    </>
  )
}

export default Home
