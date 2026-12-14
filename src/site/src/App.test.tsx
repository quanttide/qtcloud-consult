import '@testing-library/jest-dom/vitest'
import { cleanup, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { afterEach, describe, expect, it } from 'vitest'
import { AppRoutes } from './App'
import Layout from './components/Layout'
import { example, layers, LITE_URL } from './content'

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
      '咨询方案，摆在一个清单上',
    )
    expect(
      screen.getByRole('link', { name: '打开方案清单' }),
    ).toHaveAttribute('href', LITE_URL)
  })

  it('清单三层按序：方向 → 方案 → 步骤', () => {
    expect(layers.map((layer) => layer.name)).toEqual([
      '方向',
      '方案',
      '步骤',
    ])
    expect(example).toContain('团队执行力不够')

    renderPage()

    expect(
      screen.getByRole('heading', { level: 2, name: '清单怎么摆' }),
    ).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '方向' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '方案' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '步骤' })).toBeInTheDocument()
  })

  it('未知路径回首页', () => {
    renderPage('/nope')

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '咨询方案，摆在一个清单上',
    )
  })
})
