import { members, layers, LITE_URL } from '../content'

// 首页：一句话定位 + 三层结构 + 看与写两条路；具体方案留在 Lite
function Home() {
  return (
    <>
      <section className="hero">
        <div className="hero-text">
          <p className="eyebrow">量潮咨询云</p>
          <h1>让每一份咨询方案都查得到、接得住、改得动</h1>
          <p className="lead">
            在研发中的方案按方向、方案、步骤三层摆上清单；看的人打开就懂，
            改的人提交就生效。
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
        </div>
        <aside className="hero-map" aria-label="清单三层">
          <p className="map-tag">清单三层</p>
          <ol>
            {layers.map((layer, index) => (
              <li key={layer.name}>
                <span className="map-index">{index + 1}</span>
                <span>{layer.name}</span>
              </li>
            ))}
          </ol>
        </aside>
      </section>

      <section className="layers" id="layers" aria-labelledby="layers-title">
        <h2 id="layers-title">一份方案，三层就位</h2>
        <div className="layer-grid">
          {layers.map((layer, index) => (
            <article className="layer-card" key={layer.name}>
              <span className="layer-index">{index + 1}</span>
              <h3>{layer.name}</h3>
              <p>{layer.note}</p>
            </article>
          ))}
        </div>
        <p className="section-note">
          三层是同一条线：方向定边界，方案存内容，步骤保证换个人也能照着走。
        </p>
      </section>

      <section className="members" id="members" aria-labelledby="members-title">
        <h2 id="members-title">看与写，两条路</h2>
        <div className="member-grid">
          {members.map((member) => (
            <article className="member-card" key={member.name}>
              <span className="member-tag">{member.tag}</span>
              <h3>{member.name}</h3>
              <p>{member.note}</p>
              {member.href && (
                <a
                  className="member-link"
                  href={member.href}
                  target="_blank"
                  rel="noreferrer"
                >
                  {member.linkLabel} →
                </a>
              )}
            </article>
          ))}
        </div>
      </section>
    </>
  )
}

export default Home
