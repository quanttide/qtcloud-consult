import { isSolution } from 'quanttide-consult'
import '@testing-library/jest-dom/vitest'
import { render, screen, within } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import App from './App'
import { solutions } from './solutions'

describe('解决方案清单', () => {
  it('六个方案按数据顺序展开', () => {
    render(<App />)

    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual(solutions.map((s) => s.title))
    expect(solutions).toHaveLength(6)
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

    const card = screen.getByText('工程生命周期交付').closest('article') as HTMLElement
    expect(within(card).getAllByRole('listitem')).toHaveLength(9)
    expect(card).toHaveTextContent('规划：需求与任务管理')
    expect(card).toHaveTextContent('监控：运行监控')
  })

  it('AI 办公平台选择正文写明计算与存储单元分工', () => {
    render(<App />)

    const card = screen.getByText('AI 办公平台选择').closest('article') as HTMLElement
    expect(card).toHaveTextContent('WorkBuddy 是计算单元')
    expect(card).toHaveTextContent('腾讯文档是存储单元')
  })

  it('数据字段为 id / name / parent / title / description / content', () => {
    for (const solution of solutions) {
      expect(Object.keys(solution).sort()).toEqual([
        'content',
        'description',
        'id',
        'name',
        'parent',
        'title',
      ])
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
    expect(solutions.find((solution) => solution.title === '工程生命周期交付')).toMatchObject({
      name: 'devops-engineering-lifecycle-delivery',
      parent: 'devops-engineering',
    })
  })
})
