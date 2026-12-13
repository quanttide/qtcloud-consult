import '@testing-library/jest-dom/vitest'
import { cleanup, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { afterEach, describe, expect, it } from 'vitest'
import { AppRoutes } from './App'
import Layout from './components/Layout'
import { layers, members, LITE_URL } from './content'

function renderPage(path = '/') {
  return render(
    <MemoryRouter initialEntries={[path]}>
      <Layout>
        <AppRoutes />
      </Layout>
    </MemoryRouter>,
  )
}

describe('量潮咨询云产品站', () => {
  afterEach(cleanup)

  it('首屏一句话定位，主行动指向清单', () => {
    renderPage()

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '让每一份咨询方案都查得到、接得住、改得动',
    )
    expect(
      screen.getByRole('link', { name: '看方案清单' }),
    ).toHaveAttribute('href', LITE_URL)
  })

  it('两节按序：清单三层 → 看与写', () => {
    renderPage()

    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((heading) => heading.textContent)).toEqual([
      '一份方案，三层就位',
      '看与写，两条路',
    ])
  })

  it('三层按序：方向 → 方案 → 步骤', () => {
    expect(layers.map((layer) => layer.name)).toEqual([
      '方向',
      '方案',
      '步骤',
    ])

    renderPage()

    expect(screen.getByRole('heading', { name: '方向' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '方案' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '步骤' })).toBeInTheDocument()
  })

  it('看与写两只手：Lite 有入口，数据面与契约各一张卡', () => {
    expect(members.map((member) => member.tag)).toEqual(['看', '写', '一份'])

    renderPage()

    expect(
      screen.getByRole('heading', { name: 'Lite · 清单站' }),
    ).toBeInTheDocument()
    expect(
      screen.getByRole('heading', { name: 'Provider · 数据面' }),
    ).toBeInTheDocument()
    expect(
      screen.getByRole('heading', { name: '同一份契约' }),
    ).toBeInTheDocument()
    expect(screen.getByRole('link', { name: /去看清单/ })).toHaveAttribute(
      'href',
      LITE_URL,
    )
  })

  it('未知路径回首页', () => {
    renderPage('/nope')

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '让每一份咨询方案都查得到、接得住、改得动',
    )
  })
})
