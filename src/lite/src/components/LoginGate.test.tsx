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

  it('未登录只给登录表单', () => {
    render(<LoginGate />)

    expect(screen.getByRole('heading', { name: '登录' })).toBeInTheDocument()
    expect(screen.getByLabelText('用户名')).toBeInTheDocument()
    expect(screen.getByLabelText('密码')).toBeInTheDocument()
  })

  it('已登录显示账号卡与退出，不再显示登录表单', () => {
    auth.token = 'test-token'
    auth.info = { username: 'tester', nickname: '测试员' }

    render(<LoginGate />)

    expect(screen.getByText('测试员')).toBeInTheDocument()
    expect(screen.getByText('@tester')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '退出' })).toBeInTheDocument()
    expect(screen.queryByLabelText('用户名')).not.toBeInTheDocument()
  })
})
