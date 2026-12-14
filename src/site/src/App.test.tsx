import '@testing-library/jest-dom/vitest'
import { cleanup, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { afterEach, describe, expect, it } from 'vitest'
import { AppRoutes } from './App'
import Layout from './components/Layout'
import { layers, layersNote, LITE_URL } from './content'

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
      '解决方案的孵化容器',
    )
    expect(
      screen.getByRole('link', { name: '看方案清单' }),
    ).toHaveAttribute('href', LITE_URL)
  })

  it('清单三层按序：方向 → 方案 → 步骤', () => {
    expect(layers).toEqual(['方向', '方案', '步骤'])
    expect(layersNote).toContain('方向定边界')

    renderPage()

    expect(
      screen.getByRole('heading', { level: 2, name: '清单三层' }),
    ).toBeInTheDocument()
    const line = screen.getByText('方向').closest('.layer-line')
    expect(line).toHaveTextContent('方向→方案→步骤')
  })

  it('未知路径回首页', () => {
    renderPage('/nope')

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '解决方案的孵化容器',
    )
  })
})
