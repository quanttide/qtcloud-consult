import type { ReactNode } from 'react'
import { EXTERNAL_LINKS, ROUTE_PATHS } from '../routes'

// 站点外框：导航 + 内容区 + 页脚，路由出口由调用方以 children 传入
function Layout({ children }: { children: ReactNode }) {
  return (
    <div className="app">
      <header className="site-header">
        <div className="wrap nav">
          <a className="brand" href={ROUTE_PATHS.home}>
            <span className="mark">
              <svg viewBox="0 0 24 24" fill="none">
                <path
                  d="M3 14.5c3.2-5.4 6.2-5.4 9.2 0 2.8 5 5.7 5 8.8-.2"
                  stroke="white"
                  strokeWidth="2.6"
                  strokeLinecap="round"
                />
                <path
                  d="M3 9.5c3.2-5.4 6.2-5.4 9.2 0 2.8 5 5.7 5 8.8-.2"
                  stroke="white"
                  strokeWidth="2.6"
                  strokeLinecap="round"
                  opacity=".55"
                />
              </svg>
            </span>
            量潮咨询云
          </a>
          <nav className="links">
            <a href="#story">产品理念</a>
            <a href={EXTERNAL_LINKS.lite} target="_blank" rel="noreferrer">
              解决方案
            </a>
            <a href="#principle">关于容器</a>
            <a
              className="nav-cta"
              href={EXTERNAL_LINKS.lite}
              target="_blank"
              rel="noreferrer"
            >
              开始探索&nbsp; →
            </a>
          </nav>
        </div>
      </header>

      <main>{children}</main>

      <footer className="site-footer wrap">
        <span>© 量潮咨询云</span>
        <span>解决方案的孵化容器</span>
      </footer>
    </div>
  )
}

export default Layout
