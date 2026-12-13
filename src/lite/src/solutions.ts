/**
 * 咨询解决方案清单的数据契约与读取入口。
 *
 * 数据在 `data/solutions.json`，本文件只留类型与带类型的导出；结构对齐咨询档案
 * （quanttide-profile-of-consulting-management）：方案 → 描述 → 正文。方法本体
 * 在各域 handbook，这里只存标题、描述与 Markdown 正文。
 */

import raw from './data/solutions.json'

export interface Solution {
  /** 方向键：同一方向的方案共用一个值 */
  name: string
  title: string
  description: string
  /** 正文：Markdown */
  content: string
}

export const solutions = raw.solutions as Solution[]
