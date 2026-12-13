/**
 * 咨询解决方案清单的读取入口。
 *
 * 数据在 `data/solutions.json`；`Solution` 类型来自标准库 `quanttide-consult`，
 * 与其它语言包共用同一份字段口径。结构对齐咨询档案
 * （quanttide-profile-of-consulting-management）：方案 → 描述 → 正文。
 */

import type { Solution } from 'quanttide-consult'
import raw from './data/solutions.json'

export type { Solution }

export const solutions = raw.solutions as Solution[]
