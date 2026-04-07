# FeedLens Design System

> ui-ux-pro-max + Knowledge Base/Productivity 팔레트 기반
> 스타일: Flat Design | 스택: Next.js 16 + Tailwind CSS + shadcn/ui v4

---

## 스타일 방향

**Flat Design** — 2D, 미니멀, 그림자 없음, 깔끔한 라인, 타이포그래피 중심.
SaaS/대시보드/생산성 도구에 최적. WCAG AAA 접근성.

**분위기:** 전문적이면서 친근한 지식 도구. Notion/Readwise 계열.
콘텐츠가 주인공. UI는 뒤로 빠진다.

---

## 컬러 시스템

### Light Mode

| Role | Hex | Tailwind | CSS Variable |
|------|-----|----------|--------------|
| Primary | `#2563EB` | `blue-600` | `--primary` |
| On Primary | `#FFFFFF` | `white` | `--primary-foreground` |
| Secondary | `#475569` | `slate-600` | `--secondary` |
| On Secondary | `#FFFFFF` | `white` | `--secondary-foreground` |
| Accent | `#059669` | `emerald-600` | `--accent` |
| On Accent | `#FFFFFF` | `white` | `--accent-foreground` |
| Background | `#F8FAFC` | `slate-50` | `--background` |
| Foreground | `#0F172A` | `slate-900` | `--foreground` |
| Card | `#FFFFFF` | `white` | `--card` |
| Card Foreground | `#0F172A` | `slate-900` | `--card-foreground` |
| Muted | `#F1F5F9` | `slate-100` | `--muted` |
| Muted Foreground | `#64748B` | `slate-500` | `--muted-foreground` |
| Border | `#E2E8F0` | `slate-200` | `--border` |
| Destructive | `#DC2626` | `red-600` | `--destructive` |
| Ring | `#2563EB` | `blue-600` | `--ring` |

### Dark Mode

| Role | Hex | Tailwind |
|------|-----|----------|
| Primary | `#3B82F6` | `blue-500` |
| Background | `#0F172A` | `slate-900` |
| Foreground | `#F8FAFC` | `slate-50` |
| Card | `#1E293B` | `slate-800` |
| Muted | `#334155` | `slate-700` |
| Border | `#475569` | `slate-600` |

### 시맨틱 컬러

| 용도 | Light | Dark | 사용처 |
|------|-------|------|--------|
| Success | `#059669` | `#10B981` | 수집 완료, 임베딩 성공 |
| Warning | `#D97706` | `#FBBF24` | 부분 성공, 인덱싱 대기 |
| Error | `#DC2626` | `#F87171` | 실패, 에러 상태 |
| Info | `#2563EB` | `#60A5FA` | 진행 중, 안내 |

### Sentiment 컬러 (인사이트 카드)

| Sentiment | 아이콘 | 컬러 |
|-----------|--------|------|
| Positive | `ThumbsUp` (Lucide) | `emerald-500` |
| Neutral | `Minus` (Lucide) | `slate-400` |
| Negative | `ThumbsDown` (Lucide) | `red-400` |
| Mixed | `ArrowLeftRight` (Lucide) | `amber-500` |

---

## 타이포그래피

### 폰트

| 용도 | 폰트 | Weight | 이유 |
|------|------|--------|------|
| Heading + Body | Plus Jakarta Sans | 300-700 | friendly, modern, SaaS, clean, professional |

```css
@import url('https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@300;400;500;600;700&display=swap');
```

### 타입 스케일 (Base 16px)

| Level | Size | Weight | Line Height | 용도 |
|-------|------|--------|-------------|------|
| Display | 36px / 2.25rem | 700 | 1.2 | 랜딩 히어로 |
| H1 | 30px / 1.875rem | 700 | 1.3 | 페이지 제목 |
| H2 | 24px / 1.5rem | 600 | 1.35 | 섹션 제목 |
| H3 | 20px / 1.25rem | 600 | 1.4 | 카드 제목 |
| Body | 16px / 1rem | 400 | 1.6 | 본문 텍스트 |
| Body Small | 14px / 0.875rem | 400 | 1.5 | 보조 텍스트 |
| Caption | 12px / 0.75rem | 500 | 1.4 | 태그, 메타 정보 |

---

## 간격 시스템

**4px/8px 증분 체계** (Tailwind 기본)

| Token | Value | 용도 |
|-------|-------|------|
| `space-1` | 4px | 아이콘과 텍스트 사이 |
| `space-2` | 8px | 관련 요소 간 간격 |
| `space-3` | 12px | 인라인 요소 간격 |
| `space-4` | 16px | 컴포넌트 내부 패딩 |
| `space-6` | 24px | 카드 패딩 |
| `space-8` | 32px | 섹션 간 간격 |
| `space-12` | 48px | 페이지 섹션 구분 |

---

## 레이아웃

### Breakpoints

| Name | Width | 용도 |
|------|-------|------|
| `sm` | 640px | 모바일 가로 |
| `md` | 768px | 태블릿 |
| `lg` | 1024px | 데스크톱 |
| `xl` | 1280px | 와이드 데스크톱 |

### 컨테이너

- 최대 너비: `max-w-7xl` (1280px)
- 사이드바: 240px (데스크톱), 모바일에서 숨김
- 콘텐츠 영역: `max-w-3xl` (본문), `max-w-5xl` (카드 그리드)

### 카드 그리드

- 데스크톱: 3열 (`grid-cols-3 gap-6`)
- 태블릿: 2열 (`md:grid-cols-2`)
- 모바일: 1열 (`grid-cols-1`)

---

## 컴포넌트 토큰

### Border Radius

| Token | Value | 용도 |
|-------|-------|------|
| `rounded-md` | 6px | 버튼, 입력 |
| `rounded-lg` | 8px | 카드 |
| `rounded-xl` | 12px | 모달, 시트 |
| `rounded-full` | 9999px | 태그 칩, 아바타 |

### 그림자 (Flat Design이므로 최소한)

| Token | 용도 |
|-------|------|
| `shadow-none` | 기본 카드 (border로 구분) |
| `shadow-sm` | 호버 시 미세한 엘리베이션 |

---

## 모션 가이드

| 전환 | Duration | Easing | 용도 |
|------|----------|--------|------|
| 호버 | 150ms | ease-out | 버튼, 카드 호버 |
| 상태 변경 | 200ms | ease-in-out | 좋아요 토글, 탭 전환 |
| 페이지 전환 | 300ms | ease-out | 라우트 전환 |
| 스켈레톤 | 1.5s | linear (반복) | 로딩 shimmer |

`prefers-reduced-motion` 존중: 애니메이션 비활성화 또는 즉시 전환.

---

## 아이콘

**Lucide React** (shadcn/ui 기본)

| 용도 | 아이콘 |
|------|--------|
| 수집/추가 | `Plus`, `Link` |
| 검색 | `Search` |
| 인사이트 | `Lightbulb`, `Sparkles` |
| 좋아요 | `Heart` (outline/filled) |
| 공유 | `Share2` |
| 트렌딩 | `TrendingUp` |
| 태그 | `Tag` |
| YouTube | `Youtube` (또는 커스텀 SVG) |
| 에러 | `AlertCircle` |
| 성공 | `CheckCircle` |
| 로딩 | `Loader2` (spin) |

---

## 접근성 요건

- 텍스트 대비: 4.5:1 이상 (WCAG AA)
- 인터랙티브 요소: `cursor-pointer` + focus ring (`ring-2 ring-offset-2`)
- 키보드 네비게이션: Tab 순서 = 시각적 순서
- 스크린 리더: `aria-label` (아이콘 버튼), `aria-live="polite"` (토스트)
- 터치 타겟: 최소 44x44px
- 축소 모션: `prefers-reduced-motion` 지원

---

## Anti-Patterns (피해야 할 것)

- 이모지를 아이콘으로 사용하지 않기 (SVG only)
- 하드코딩된 hex 값 대신 시맨틱 토큰 사용
- 그림자 남용하지 않기 (Flat Design)
- 한 화면에 1개 Primary CTA만
- placeholder-only 라벨 사용 금지
- color-only 정보 전달 금지 (아이콘/텍스트 병행)
