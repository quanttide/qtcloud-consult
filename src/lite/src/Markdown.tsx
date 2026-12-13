/**
 * 极简 Markdown 渲染：方案正文在 `data/solutions.json` 里以 Markdown 存放。
 *
 * 只支持正文里实际用到的写法——标题、段落、无序/有序列表、**粗体**、`行内代码`，
 * 不做完整 Markdown 解析（不引第三方渲染器）。遇到没覆盖的语法按普通文本输出，不会丢内容。
 */
import type { ReactNode } from 'react'

/** 行内标记：**粗体** 与 `代码` */
function inline(text: string, keyPrefix: string): ReactNode[] {
  const out: ReactNode[] = []
  const pattern = /(\*\*[^*]+\*\*|`[^`]+`)/g
  let last = 0
  let match: RegExpExecArray | null
  let i = 0

  while ((match = pattern.exec(text)) !== null) {
    if (match.index > last) {
      out.push(text.slice(last, match.index))
    }
    const token = match[0]
    if (token.startsWith('**')) {
      out.push(<strong key={`${keyPrefix}-b${i++}`}>{token.slice(2, -2)}</strong>)
    } else {
      out.push(<code key={`${keyPrefix}-c${i++}`}>{token.slice(1, -1)}</code>)
    }
    last = match.index + token.length
  }
  if (last < text.length) {
    out.push(text.slice(last))
  }
  return out
}

export function Markdown({ text }: { text: string }) {
  const blocks = text.split(/\n{2,}/).filter((block) => block.trim() !== '')

  return (
    <>
      {blocks.map((block, bi) => {
        const lines = block.split('\n')
        const head = lines[0].match(/^(#{1,4})\s+(.*)$/)
        if (head) {
          const level = Math.min(head[1].length + 2, 6) // 页面 h1 已占用，正文从 h3 起
          const Tag = `h${level}` as 'h3' | 'h4' | 'h5' | 'h6'
          return <Tag key={bi}>{inline(head[2], `h${bi}`)}</Tag>
        }
        if (lines.every((line) => /^[-*]\s+/.test(line.trim()))) {
          return (
            <ul key={bi}>
              {lines.map((line, li) => (
                <li key={li}>{inline(line.trim().replace(/^[-*]\s+/, ''), `u${bi}-${li}`)}</li>
              ))}
            </ul>
          )
        }
        if (lines.every((line) => /^\d+[.)]\s+/.test(line.trim()))) {
          return (
            <ol key={bi}>
              {lines.map((line, li) => (
                <li key={li}>{inline(line.trim().replace(/^\d+[.)]\s+/, ''), `o${bi}-${li}`)}</li>
              ))}
            </ol>
          )
        }
        return <p key={bi}>{inline(lines.join(' '), `p${bi}`)}</p>
      })}
    </>
  )
}
