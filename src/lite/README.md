# qtcloud-consult-lite

量潮咨询的**解决方案清单**——在研发中的那本清单，与咨询档案（quanttide-profile-of-consulting-management）分工。底部两个导航：**方案**公开看清单，**我的**登录后看账号。

- **这里**：全部在研发中的方案，带描述与 Markdown 正文
- **咨询档案**：方案的正本，兼记关系档案，步骤分解以档案为准

## 方向

| 方向 | 方案 |
|---|---|
| AI 办公 | 量潮AI办公解决方案 |
| AI 编程 | 量潮AI编程解决方案 |
| 软件工程 | 量潮软件工程解决方案、量潮软件工程问题收集解决方案、整理：从日志到档案 |

## 开发

```bash
npm install
npm test        # vitest
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

## 结构

```
src/
├── solutions.ts          # 从 provider 取清单，按标准库 Solution 校验
├── Markdown.tsx          # Markdown 渲染（react-markdown + remark-gfm）
├── App.tsx               # 底部双导航、方案卡片列表与详情
├── components/LoginGate.tsx  # 「我的」页：未登录给表单，登录后给账号卡
└── App.test.tsx          # 取数、渲染、导航与错误态断言（夹具内联）
```

## 许可

随仓库 [CC BY 4.0](../../LICENSE)。
