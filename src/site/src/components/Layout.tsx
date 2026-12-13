import type { ReactNode } from 'react'
import { EXTERNAL_LINKS, ROUTE_PATHS } from '../routes'

// 站点外框：导航 + 内容区 + 页脚，路由出口由调用方以 children 传入
function Layout({ children }: { children: ReactNode }) {
  return (
    <div className="app">
      <nav className="site-nav">
        <div className="nav-inner">
          <a className="site-brand" href={ROUTE_PATHS.home}>
            量潮咨询云
          </a>
          <div className="site-links">
            <a href="#layers">清单</a>
            <a href="#members">看与写</a>
            <a href={EXTERNAL_LINKS.lite} target="_blank" rel="noreferrer">
              Lite
            </a>
          </div>
        </div>
      </nav>

      <div className="content">{children}</div>

      <footer className="site-footer">
        <span>量潮咨询云 · 方案清单与数据面</span>
        <div className="footer-links">
          <a href={EXTERNAL_LINKS.lite} target="_blank" rel="noreferrer">
            Lite
          </a>
          <a href={EXTERNAL_LINKS.github} target="_blank" rel="noreferrer">
            GitHub
          </a>
        </div>
      </footer>
    </div>
  )
}

export default Layout
