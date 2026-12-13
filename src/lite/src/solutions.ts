/**
 * 咨询解决方案清单的读取入口。
 *
 * 数据在 provider 的 `GET /solutions`，本文件只负责取与校验；
 * `Solution` 类型来自标准库 `quanttide-consult`，与其它语言包共用同一份字段口径。
 * 读接口公开，不需要令牌。
 */

import { isSolution, type Solution } from 'quanttide-consult'

export type { Solution }

/** 清单加载失败的原因，照实带给页面，不吞成「请重试」。 */
export class SolutionsError extends Error {}

/** provider 基址来自构建期注入；缺了就是配置错，启动即报，不静默回落到本地数据。 */
export function providerUrl(): string {
  const url = import.meta.env.VITE_QTCLOUD_CONSULT_PROVIDER_URL
  if (!url) {
    throw new SolutionsError('未配置 VITE_QTCLOUD_CONSULT_PROVIDER_URL')
  }
  return url.replace(/\/+$/, '')
}

export async function fetchSolutions(signal?: AbortSignal): Promise<Solution[]> {
  const url = `${providerUrl()}/solutions`
  let res: Response
  try {
    res = await fetch(url, { signal })
  } catch (err) {
    throw new SolutionsError(`取清单失败：${err instanceof Error ? err.message : String(err)}`)
  }
  if (!res.ok) {
    throw new SolutionsError(`取清单失败：接口返回 ${res.status}`)
  }
  const body: unknown = await res.json()
  if (!Array.isArray(body)) {
    throw new SolutionsError('取清单失败：接口没回数组')
  }
  const bad = body.filter((item) => !isSolution(item))
  if (bad.length > 0) {
    throw new SolutionsError(`取清单失败：${bad.length} 条不符合方案结构`)
  }
  return body as Solution[]
}
