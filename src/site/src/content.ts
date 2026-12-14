/**
 * 产品站只讲容器本身：云平台是解决方案的孵化容器。
 * 具体方案、正文与步骤都在 Lite，这里不复制。
 */

export const LITE_URL = 'https://lite.consult.cloud.quanttide.com/'

export interface Layer {
  name: string
  note: string
}

export const layers: Layer[] = [
  {
    name: '方向',
    note: '方案归在哪个方向——软件工程、学习管理、咨询管理，先定边界。',
  },
  {
    name: '方案',
    note: '标题、描述与正文收成一条记录，不散在聊天记录和零散文档里。',
  },
  {
    name: '步骤',
    note: '按顺序写清楚，换个人照着也能走。',
  },
]

export const example =
  '比如遇到「团队执行力不够」：先翻清单里有没有现成方案；没有就诊断、建模、设计、验证，把验证过的做法写成步骤，放回清单。'

export const usage =
  '看的人打开清单就能读；改的人通过接口提交、替换一条方案，不用改页面，也不用重新发版。'
