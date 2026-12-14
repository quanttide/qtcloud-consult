import { principle, steps } from '../content'
import StoryArt from '../components/StoryArt'
import { EXTERNAL_LINKS } from '../routes'

function Home() {
  return (
    <>
      <section className="hero wrap">
        <div className="eyebrow">SOLUTION INCUBATION CLOUD</div>
        <h1>
          让解决方案<span>持续生长。</span>
        </h1>
        <p className="sub">量潮咨询云 · 解决方案的孵化容器</p>
        <div className="actions">
          <a
            className="btn primary"
            href={EXTERNAL_LINKS.lite}
            target="_blank"
            rel="noreferrer"
          >
            浏览解决方案 <span>→</span>
          </a>
          <a className="btn secondary" href="#principle">
            了解产品
          </a>
        </div>
      </section>

      <section className="story wrap" id="story">
        <div className="story-head">
          <h2>从一次实践，到持续生长</h2>
          <p>真实的咨询工作 · 可复用的方法 · 持续演进的方案</p>
        </div>
        <div className="story-grid">
          {steps.map((step, index) => (
            <article className="step" key={step.num}>
              <div className="art">
                <StoryArt kind={step.art} />
              </div>
              <div className="stepnum">
                {step.num} / {step.slug}
              </div>
              <h3>{step.title}</h3>
              <p>{step.note}</p>
              {index < steps.length - 1 && <span className="connector" />}
            </article>
          ))}
        </div>
      </section>

      <section className="principle wrap" id="principle">
        <div>
          <div className="label">{principle.label}</div>
          <h2>{principle.title}</h2>
        </div>
        <p>{principle.note}</p>
      </section>
    </>
  )
}

export default Home
