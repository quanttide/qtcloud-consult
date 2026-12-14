/**
 * 方案正文的 Markdown 渲染，交给 react-markdown（GFM 由 remark-gfm 提供）。
 *
 * 页面标题占用 h1、卡片标题占用 h2，正文标题整体下移两级以保持页面层级。
 */
import type { ComponentProps } from 'react'
import ReactMarkdown, { type Components } from 'react-markdown'
import remarkGfm from 'remark-gfm'

const components: Components = {
  h1: ({ children }: ComponentProps<'h3'>) => <h3>{children}</h3>,
  h2: ({ children }: ComponentProps<'h4'>) => <h4>{children}</h4>,
  h3: ({ children }: ComponentProps<'h5'>) => <h5>{children}</h5>,
  h4: ({ children }: ComponentProps<'h6'>) => <h6>{children}</h6>,
  h5: ({ children }: ComponentProps<'h6'>) => <h6>{children}</h6>,
  h6: ({ children }: ComponentProps<'h6'>) => <h6>{children}</h6>,
}

export function Markdown({ text }: { text: string }) {
  return (
    <ReactMarkdown remarkPlugins={[remarkGfm]} components={components}>
      {text}
    </ReactMarkdown>
  )
}
