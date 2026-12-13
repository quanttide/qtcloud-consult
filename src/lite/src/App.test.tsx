import { isSolution } from 'quanttide-consult'
import '@testing-library/jest-dom/vitest'
import { render, screen, within } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

// 清单页假设已登录：这里桩掉登录门，专测清单渲染
vi.mock('react-quanttide-auth', () => ({
  useAuth: () => ({
    token: 'test-token',
    info: { sub: 'u_test', username: 'tester', nickname: '测试员' },
    infoError: null,
    login: vi.fn(),
    register: vi.fn(),
    logout: vi.fn(),
    reload: vi.fn(),
  }),
  AuthProvider: ({ children }: { children: React.ReactNode }) => children,
}))

import App from './App'
import { solutions } from './solutions'

describe('解决方案清单', () => {
  it('五个方案按数据顺序展开', () => {
    render(<App />)

    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual(solutions.map((s) => s.title))
    expect(solutions).toHaveLength(5)
  })

  it('每张卡片都有描述与 Markdown 正文', () => {
    render(<App />)

    for (const solution of solutions) {
      expect(screen.getByText(solution.title)).toBeInTheDocument()
      expect(screen.getByText(solution.description)).toBeInTheDocument()
    }
  })

  it('步骤以有序列表渲染', () => {
    render(<App />)

    const card = screen
      .getByText('量潮软件工程问题收集解决方案')
      .closest('article') as HTMLElement
    expect(within(card).getAllByRole('listitem')).toHaveLength(3)
    expect(card).toHaveTextContent('存放：一级文件夹按领域')
    expect(card).toHaveTextContent('流向单向')
  })

  it('AI 办公工作流正文写明计算与存储单元分工', () => {
    render(<App />)

    const card = screen.getByText('量潮AI办公解决方案').closest('article') as HTMLElement
    expect(card).toHaveTextContent('WorkBuddy 作计算单元')
    expect(card).toHaveTextContent('腾讯文档作存储单元')
  })

  it('父方案不带 parent，子方案指回 software-engineering', () => {
    const parents = solutions.filter((solution) => solution.parent === undefined)
    const children = solutions.filter((solution) => solution.parent !== undefined)

    expect(parents.map((solution) => solution.name).sort()).toEqual([
      'software-engineering',
      'vibe-coding',
      'vibe-working',
    ])
    expect(children.map((solution) => solution.name).sort()).toEqual([
      'software-engineering-collect',
      'software-engineering-organize',
    ])
    expect(children.every((solution) => solution.parent === 'software-engineering')).toBe(true)
  })

  it('必填字段齐备，parent 只在子方案出现', () => {
    const required = ['content', 'description', 'id', 'name', 'title']

    for (const solution of solutions) {
      const keys = Object.keys(solution)
      for (const key of required) {
        expect(keys).toContain(key)
      }
      expect('parent' in solution).toBe(Boolean(solution.parent))
    }
  })

  it('每条方案都通过标准库校验，且 id 唯一', () => {
    const ids = solutions.map((solution) => solution.id)
    expect(new Set(ids).size).toBe(ids.length)
    expect(solutions.every(isSolution)).toBe(true)
  })

  it('子方案各有唯一 name，并指回父方案', () => {
    const names = solutions.map((solution) => solution.name)
    expect(new Set(names).size).toBe(names.length)
    expect(
      solutions.find((solution) => solution.name === 'software-engineering-collect')
    ).toMatchObject({
      parent: 'software-engineering',
    })
  })
})
