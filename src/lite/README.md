# qtcloud-consult-lite

量潮咨询的**解决方案清单**——在研发中的那本清单，与咨询档案（quanttide-profile-of-consulting-management）分工：

- **这里**：全部在研发中的方案，带描述与 Markdown 正文
- **咨询档案**：方案的正本，兼记关系档案，步骤分解以档案为准

## 方向

| 方向 | 方案 |
|---|---|
| AI 办公工作流 | AI 办公工作流解决方案 |
| AI 编程 | AI 编程解决方案 |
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
├── data/solutions.json   # 方案数据（id / name / parent / title / description / content）
├── solutions.ts          # Solution 类型从 quanttide-consult 引入 + 带类型的导出
├── Markdown.tsx          # 极简 Markdown 渲染（标题、段落、列表、粗体、行内代码）
├── App.tsx               # 方案卡片列表
└── App.test.tsx          # 渲染顺序、描述、Markdown 正文断言
```

## 许可

随仓库 [CC BY 4.0](../../LICENSE)。
