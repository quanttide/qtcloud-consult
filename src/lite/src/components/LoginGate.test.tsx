import '@testing-library/jest-dom/vitest'
import { render, screen } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'

const auth = {
  token: null as string | null,
  info: null as { username?: string; nickname?: string } | null,
  infoError: null,
  login: vi.fn(),
  register: vi.fn(),
  logout: vi.fn(),
  reload: vi.fn(),
}

vi.mock('react-quanttide-auth', () => ({ useAuth: () => auth }))

import LoginGate from './LoginGate'

describe('登录门', () => {
  beforeEach(() => {
    auth.token = null
    auth.info = null
  })

  it('未登录只给登录卡，不出清单内容', () => {
    render(
      <LoginGate>
        <p>清单内容</p>
      </LoginGate>,
    )

    expect(screen.getByRole('heading', { name: '登录后查看清单' })).toBeInTheDocument()
    expect(screen.getByLabelText('用户名')).toBeInTheDocument()
    expect(screen.getByLabelText('密码')).toBeInTheDocument()
    expect(screen.queryByText('清单内容')).not.toBeInTheDocument()
  })

  it('已登录放行内容，并显示账号与退出', () => {
    auth.token = 'test-token'
    auth.info = { username: 'tester', nickname: '测试员' }

    render(
      <LoginGate>
        <p>清单内容</p>
      </LoginGate>,
    )

    expect(screen.getByText('清单内容')).toBeInTheDocument()
    expect(screen.getByText('已登录：测试员')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '退出' })).toBeInTheDocument()
    expect(screen.queryByLabelText('用户名')).not.toBeInTheDocument()
  })
})
