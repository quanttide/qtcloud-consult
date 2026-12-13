/**
 * 产品站只讲清单本身：三层怎么摆、看与写各走哪条路。
 * 具体方案、正文与步骤都在 Lite，这里不复制。
 */

export interface Layer {
  name: string
  note: string
}

export interface Member {
  tag: string
  name: string
  note: string
  href?: string
  linkLabel?: string
}

export const LITE_URL = 'https://lite.consult.cloud.quanttide.com/'

export const layers: Layer[] = [
  {
    name: '方向',
    note: '方案归在哪个方向上，先定边界；同一方向的方案摆在一起。',
  },
  {
    name: '方案',
    note: '标题、描述与正文收成一条记录，不散在聊天记录和零散文档里。',
  },
  {
    name: '步骤',
    note: '正文按顺序写清楚，换个人照着也能走，而不是只留在作者脑子里。',
  },
]

export const members: Member[] = [
  {
    tag: '看',
    name: 'Lite · 清单站',
    note: '在研发中的方案按三层摆开，打开就能读；清单是静态站，看到的就是上架的那一份。',
    href: LITE_URL,
    linkLabel: '去看清单',
  },
  {
    tag: '写',
    name: 'Provider · 数据面',
    note: '接口提交、替换与删除方案，持久化走对象存储；改内容不用改前端数据文件，也不用发版。',
  },
  {
    tag: '一份',
    name: '同一份契约',
    note: '方案字段与校验取自标准库 quanttide-consult，两个成员接同一个模型，不各存一份。',
  },
]
