import type { StoryStep } from '../content'

function DiscoverArt() {
  return (
    <svg viewBox="0 0 280 220" fill="none" role="img" aria-label="咨询团队诊断企业问题的场景">
      <defs>
        <linearGradient id="g1" x1="0" y1="0" x2="1" y2="1">
          <stop stopColor="#b9a8ff" />
          <stop offset="1" stopColor="#6651c9" />
        </linearGradient>
      </defs>
      <path d="M0 172H280" stroke="#6d668f" opacity=".4" />
      <rect x="62" y="35" width="156" height="102" rx="7" fill="#242b3d" stroke="#9583dc" />
      <rect x="72" y="45" width="136" height="82" rx="3" fill="#111827" />
      <path
        d="M87 105l24-22 20 11 23-29 26 16 17-13"
        stroke="#a995ff"
        strokeWidth="2.4"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <circle cx="111" cy="83" r="3" fill="#d8ceff" />
      <circle cx="154" cy="65" r="3" fill="#d8ceff" />
      <path d="M128 137v12m-20 0h40" stroke="#8b90a7" strokeWidth="3" strokeLinecap="round" />
      <circle cx="47" cy="131" r="13" fill="#d5b8a4" />
      <path d="M27 183c2-28 9-39 20-39s20 11 22 39" fill="#6662a7" />
      <circle cx="235" cy="132" r="13" fill="#c69b83" />
      <path d="M215 183c2-28 9-39 20-39s20 11 22 39" fill="#474f70" />
      <path d="M46 105l20-16m169 13-17-13" stroke="#b8a8ff" strokeWidth="1.5" strokeDasharray="3 4" />
      <rect x="91" y="164" width="98" height="7" rx="3.5" fill="#6d668f" opacity=".55" />
    </svg>
  )
}

function PracticeArt() {
  return (
    <svg viewBox="0 0 280 220" fill="none" role="img" aria-label="咨询团队在工作坊中验证方法">
      <rect x="28" y="31" width="224" height="133" rx="9" fill="#20283a" stroke="#8173c9" />
      <rect x="40" y="43" width="200" height="109" rx="4" fill="#111827" />
      <path d="M55 69h55M55 82h37M55 95h48" stroke="#7f8ba8" strokeWidth="3" strokeLinecap="round" />
      <rect x="132" y="58" width="88" height="75" rx="4" fill="#24243c" stroke="#7563c7" />
      <path
        d="M145 117V99m17 18V85m17 32V73m17 44V92"
        stroke="#a995ff"
        strokeWidth="8"
        strokeLinecap="round"
      />
      <path d="M140 164v12m-28 0h56" stroke="#8b90a7" strokeWidth="3" strokeLinecap="round" />
      <circle cx="48" cy="185" r="11" fill="#d4ad97" />
      <path d="M30 220c2-21 8-28 18-28s16 7 18 28" fill="#7770bb" />
      <circle cx="231" cy="185" r="11" fill="#c99d83" />
      <path d="M213 220c2-21 8-28 18-28s16 7 18 28" fill="#4c5879" />
      <path d="M78 187h122" stroke="#a995ff" strokeWidth="1.5" strokeDasharray="4 5" />
    </svg>
  )
}

function CodifyArt() {
  return (
    <svg viewBox="0 0 280 220" fill="none" role="img" aria-label="将咨询经验整理成结构化方案">
      <path d="M55 53h143a9 9 0 019 9v105H64a9 9 0 01-9-9V53z" fill="#262b40" stroke="#8878d2" />
      <path d="M67 42h143a9 9 0 019 9v105H76a9 9 0 01-9-9V42z" fill="#34304f" stroke="#9b89eb" />
      <rect x="81" y="53" width="126" height="91" rx="5" fill="#151a2a" />
      <rect x="93" y="66" width="32" height="28" rx="5" fill="#7965d5" />
      <path d="M137 72h55M137 83h43M93 108h99M93 120h77" stroke="#a9a3c9" strokeWidth="3" strokeLinecap="round" />
      <path d="M102 157h114l-10 19H92z" fill="#57527c" stroke="#9b89eb" />
      <path d="M115 176h77" stroke="#b9aaff" strokeWidth="2" strokeLinecap="round" />
      <circle cx="211" cy="47" r="15" fill="#8a72ed" />
      <path d="M204 47l5 5 9-11" stroke="white" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  )
}

function EvolveArt() {
  return (
    <svg viewBox="0 0 280 220" fill="none" role="img" aria-label="多个企业项目复用并反馈优化方案">
      <ellipse cx="140" cy="174" rx="104" ry="20" fill="#7561cf" opacity=".13" stroke="#9a86ff" />
      <path
        d="M58 166c23-39 54-54 82-54s59 15 82 54"
        stroke="#8974ed"
        strokeWidth="1.6"
        strokeDasharray="4 5"
      />
      <g stroke="#b7a6ff" strokeWidth="1.4">
        <path d="M140 48v64M83 84l57 28 57-28M83 84v43l57 27 57-27V84" />
      </g>
      <g fill="#3c3566" stroke="#a995ff">
        <path d="M140 26l26 14v29l-26 15-26-15V40z" />
        <path d="M83 68l20 11v23l-20 12-20-12V79z" />
        <path d="M197 68l20 11v23l-20 12-20-12V79z" />
      </g>
      <g fill="#9e8aff">
        <path d="M140 26l26 14-26 15-26-15z" />
        <path d="M83 68l20 11-20 12-20-12z" />
        <path d="M197 68l20 11-20 12-20-12z" />
      </g>
      <circle cx="140" cy="145" r="8" fill="#d1c5ff" />
      <circle cx="83" cy="127" r="6" fill="#a995ff" />
      <circle cx="197" cy="127" r="6" fill="#a995ff" />
      <path d="M140 153v18M83 133l25 27m89-27-25 27" stroke="#b7a6ff" strokeWidth="1.5" />
    </svg>
  )
}

function StoryArt({ kind }: { kind: StoryStep['art'] }) {
  switch (kind) {
    case 'discover':
      return <DiscoverArt />
    case 'practice':
      return <PracticeArt />
    case 'codify':
      return <CodifyArt />
    case 'evolve':
      return <EvolveArt />
  }
}

export default StoryArt
