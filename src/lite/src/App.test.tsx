import { isSolution, type Solution } from 'quanttide-consult'
import '@testing-library/jest-dom/vitest'
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

// 认证状态可变：「方案」页不碰登录，「我的」页才按登录态切换表单与账号卡
const auth = {
  token: null as string | null,
  info: null as { sub?: string; username?: string; nickname?: string } | null,
  infoError: null,
  login: vi.fn(),
  register: vi.fn(),
  logout: vi.fn(),
  reload: vi.fn(),
}

vi.mock('react-quanttide-auth', () => ({
  useAuth: () => auth,
  AuthProvider: ({ children }: { children: React.ReactNode }) => children,
}))

import App from './App'

// 测试夹具：虚构方案，只验取数与渲染；清单正本在数据面，不在仓内留副本
const solutions: Solution[] = [
  {
    id: '11111111-1111-4111-8111-111111111111',
    name: 'demo',
    title: '示例方案',
    description: '用于验证清单渲染的示例方案。',
    content: '先说明一句。\n\n1. 准备材料\n2. 运行测试\n3. 确认结果',
  },
  {
    id: '22222222-2222-4222-8222-222222222222',
    name: 'demo-child',
    parent: 'demo',
    title: '示例子方案',
    description: '子方案的描述。',
    content: '## 反馈\n\n- 步骤说明',
  },
]

/** 把 fetch 换成固定回包；status 与 body 分开给，测失败态用。 */
function mockFetch(status = 200, body: unknown = solutions) {
  const fn = vi.fn(async (input: RequestInfo | URL) => {
    void input // 回包固定，调用地址与次数才是被测对象
    return new Response(JSON.stringify(body), {
      status,
      headers: { 'Content-Type': 'application/json' },
    })
  })
  vi.stubGlobal('fetch', fn)
  return fn
}

beforeEach(() => {
  auth.token = null
  auth.info = null
  vi.stubEnv('QTCLOUD_CONSULT_PROVIDER_URL', 'https://api.example.com/qtcloud-consult')
})

const cardButtons = () => screen.queryAllByRole('button', { name: /^查看 / })

async function waitForCards() {
  await waitFor(() => expect(cardButtons()).toHaveLength(solutions.length))
}

afterEach(() => {
  vi.unstubAllGlobals()
  vi.unstubAllEnvs()
})

describe('解决方案清单', () => {
  it('顶部只保留居中标题「量潮咨询」', () => {
    mockFetch()
    render(<App />)

    expect(screen.getByRole('heading', { level: 1, name: '量潮咨询' })).toBeInTheDocument()
    expect(screen.queryByText('量潮咨询云Lite')).not.toBeInTheDocument()
  })

  it('向 provider 的 /solutions 取清单', async () => {
    const fetchMock = mockFetch()
    render(<App />)

    await waitFor(() => expect(fetchMock).toHaveBeenCalledTimes(1))
    expect(fetchMock.mock.calls[0][0]).toBe('https://api.example.com/qtcloud-consult/solutions')
  })

  it('取到后按接口顺序展开卡片', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    const cards = screen.getAllByRole('button', { name: /^查看 / })
    expect(cards.map((card) => card.getAttribute('aria-label'))).toEqual(
      solutions.map((s) => `查看 ${s.title}`),
    )
  })

  it('加载中给出提示', () => {
    // 永不 resolve 的 fetch：停在加载态
    vi.stubGlobal('fetch', vi.fn(() => new Promise(() => {})))
    render(<App />)

    expect(screen.getByText('清单加载中…')).toBeInTheDocument()
  })

  it('接口失败照实显示状态码，可重取', async () => {
    mockFetch(502, { code: 'upstream' })
    render(<App />)

    const alert = await screen.findByRole('alert')
    expect(alert).toHaveTextContent('取清单失败：接口返回 502')

    mockFetch()
    fireEvent.click(within(alert).getByRole('button', { name: '重取' }))
    await waitForCards()
  })

  it('接口回的不是方案结构时报错，不半截渲染', async () => {
    mockFetch(200, [{ id: 'x' }])
    render(<App />)

    const alert = await screen.findByRole('alert')
    expect(alert).toHaveTextContent('1 条不符合方案结构')
  })

  it('每张卡片都有标题与描述，清单不展开正文', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    for (const solution of solutions) {
      expect(screen.getByText(solution.title)).toBeInTheDocument()
      expect(screen.getByText(solution.description)).toBeInTheDocument()
    }
    expect(screen.queryByText('准备材料')).not.toBeInTheDocument()
  })

  it('点卡片进详情，正文以有序列表渲染，返回回到清单', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    fireEvent.click(screen.getByRole('button', { name: '查看 示例方案' }))

    expect(screen.getByRole('heading', { level: 2, name: '示例方案' })).toBeInTheDocument()
    const detail = screen.getByRole('region', { name: '方案详情' })
    expect(within(detail).getAllByRole('listitem')).toHaveLength(3)
    expect(detail).toHaveTextContent('准备材料')
    expect(detail).toHaveTextContent('确认结果')
    expect(screen.queryByRole('button', { name: /^查看 / })).not.toBeInTheDocument()

    fireEvent.click(screen.getByRole('button', { name: /返回/ }))
    await waitForCards()
  })

  it('详情里的 Markdown 标题照常渲染', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    fireEvent.click(screen.getByRole('button', { name: '查看 示例子方案' }))

    const detail = screen.getByRole('region', { name: '方案详情' })
    expect(within(detail).getByRole('heading', { level: 4 })).toHaveTextContent('反馈')
    expect(within(detail).getAllByRole('listitem')).toHaveLength(1)
  })

  it('测试夹具自洽：id 唯一、都过标准库校验', () => {
    const ids = solutions.map((solution) => solution.id)
    expect(new Set(ids).size).toBe(ids.length)
    for (const solution of solutions) {
      expect(isSolution(solution)).toBe(true)
    }
  })
})

describe('底部导航', () => {
  it('有「方案」与「我的」两个入口，默认停在「方案」', () => {
    mockFetch()
    render(<App />)

    const nav = screen.getByRole('navigation', { name: '主导航' })
    expect(within(nav).getByRole('button', { name: '方案' })).toHaveAttribute('aria-current', 'page')
    expect(within(nav).getByRole('button', { name: '我的' })).not.toHaveAttribute('aria-current')
  })

  it('未登录也能在「方案」看清单，不出现登录表单', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    expect(screen.queryByLabelText('用户名')).not.toBeInTheDocument()
  })

  it('未登录切到「我的」才要求登录', async () => {
    mockFetch()
    render(<App />)

    await waitForCards()
    fireEvent.click(
      within(screen.getByRole('navigation', { name: '主导航' })).getByRole('button', {
        name: '我的',
      }),
    )

    expect(screen.getByRole('heading', { name: '登录' })).toBeInTheDocument()
    expect(screen.getByLabelText('用户名')).toBeInTheDocument()
    expect(screen.queryByText('示例方案')).not.toBeInTheDocument()
  })

  it('已登录的「我的」显示账号与退出', async () => {
    auth.token = 'test-token'
    auth.info = { sub: 'u_test', username: 'tester', nickname: '测试员' }
    mockFetch()
    render(<App />)

    await waitForCards()
    fireEvent.click(
      within(screen.getByRole('navigation', { name: '主导航' })).getByRole('button', {
        name: '我的',
      }),
    )

    expect(screen.getByText('测试员')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '退出' })).toBeInTheDocument()
    expect(screen.queryByLabelText('用户名')).not.toBeInTheDocument()
  })
})
