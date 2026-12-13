/**
 * 咨询解决方案清单的数据契约与读取入口。
 *
 * 数据在 `data/solutions.json`，本文件只留类型与带类型的导出；结构对齐咨询档案
 * （quanttide-profile-of-consulting-management）：方向 → 方案 → 步骤。方法本体
 * 在各域 handbook，这里只存定位、步骤与事实源入口。
 */

import raw from './data/solutions.json'

export type Direction =
  | 'devops-engineering'
  | 'business-development'
  | 'human-resources'
  | 'product-development'
  | 'vibe-working'

export interface Solution {
  name: string
  direction: Direction
  /** 研发中：步骤已分解；待分解：方案已形成、步骤随实施补充 */
  status: 'wip' | 'draft'
  summary: string
  steps: string[]
  /** 方法本体的事实源（handbook 或咨询档案） */
  source?: string
  sourceLabel?: string
}

export interface DirectionGroup {
  key: Direction
  label: string
  note: string
}

/** 方向分组：数组顺序即页面顺序，前四个对齐四领域手册，第五个是平台选型类方案 */
export const directions = raw.directions as DirectionGroup[]

export const solutions = raw.solutions as Solution[]
