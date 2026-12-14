import '@testing-library/jest-dom/vitest'
import { cleanup, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { afterEach, describe, expect, it } from 'vitest'
import { AppRoutes } from './App'
import Layout from './components/Layout'
import { principle, steps } from './content'
import { EXTERNAL_LINKS } from './routes'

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

  it('首屏一句话定位，主行动指向解决方案', () => {
    renderPage()

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '让解决方案持续生长。',
    )
    expect(
      screen.getByRole('link', { name: /浏览解决方案/ }),
    ).toHaveAttribute('href', EXTERNAL_LINKS.lite)
  })

  it('四步按序：问题诊断 → 实践验证 → 方案沉淀 → 复用迭代', () => {
    expect(steps.map((step) => step.title)).toEqual([
      '问题诊断',
      '实践验证',
      '方案沉淀',
      '复用迭代',
    ])

    renderPage()

    steps.forEach((step) => {
      expect(
        screen.getByRole('heading', { name: step.title }),
      ).toBeInTheDocument()
    })
  })

  it('原则收口：只做容器', () => {
    renderPage()

    expect(
      screen.getByRole('heading', { level: 2, name: principle.title }),
    ).toBeInTheDocument()
  })

  it('未知路径回首页', () => {
    renderPage('/nope')

    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent(
      '让解决方案持续生长。',
    )
  })
})
