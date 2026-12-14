/**
 * 产品站只讲容器本身：云平台是解决方案的孵化容器。
 * 具体方案、正文与步骤都在 Lite，这里不复制。
 */

export interface StoryStep {
  num: string
  slug: string
  title: string
  note: string
  art: 'discover' | 'practice' | 'codify' | 'evolve'
}

export const steps: StoryStep[] = [
  {
    num: '01',
    slug: 'DISCOVER',
    title: '问题诊断',
    note: '与企业团队一起看见问题，厘清真正需要解决的困境。',
    art: 'discover',
  },
  {
    num: '02',
    slug: 'PRACTICE',
    title: '实践验证',
    note: '在项目与工作坊中反复试用，让方法经得起真实业务检验。',
    art: 'practice',
  },
  {
    num: '03',
    slug: 'CODIFY',
    title: '方案沉淀',
    note: '把有效经验整理为清晰的方案、步骤与可复用知识。',
    art: 'codify',
  },
  {
    num: '04',
    slug: 'EVOLVE',
    title: '复用迭代',
    note: '新项目再次调用方案，新的经验继续反馈、更新与生长。',
    art: 'evolve',
  },
]

export const principle = {
  label: 'OUR PRINCIPLE',
  title: '只做容器。',
  note: '容器不替人做判断。它让咨询实践中的判断留下来、找得到，并在下一次实践中继续生长。',
}
