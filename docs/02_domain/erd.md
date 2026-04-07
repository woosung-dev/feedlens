# FeedLens 데이터 모델 (ERD)

- **버전:** 1.1 (autoplan 리뷰 반영)
- **일자:** 2026-04-07

---

## 엔티티 관계도

```
User (ENT-001)
  │
  ├── 1:N ── ContentItem (ENT-002)
  │              │
  │              ├── 1:1 ── InsightSummary (ENT-003)
  │              │              │
  │              │              └── N:M ── Tag (ENT-004) [via InsightTag]
  │              │
  │              └── 1:N ── CollectionJob (ENT-005)
  │
  ├── 1:N ── SharedInsight (ENT-006)
  │              │
  │              └── 1:N ── InsightLike (ENT-007)
  │
  └── RateLimit (논리적 — daily_collection_count로 관리)
```

---

## 엔티티 상세

### ENT-001: User

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| clerk_id | VARCHAR(255) | UNIQUE, NOT NULL | Clerk 외부 ID |
| email | VARCHAR(255) | UNIQUE, NOT NULL | |
| display_name | VARCHAR(100) | NOT NULL | |
| daily_collection_count | INTEGER | DEFAULT 0 | 일일 수집 카운터 (매일 00:00 UTC 리셋) |
| last_collection_reset | DATE | | 마지막 리셋 일자 |
| created_at | TIMESTAMPTZ | NOT NULL | |
| updated_at | TIMESTAMPTZ | NOT NULL | |

### ENT-002: ContentItem

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| user_id | UUID | FK → User, NOT NULL | |
| platform | VARCHAR(20) | NOT NULL | 'youtube' (MVP), 향후 'threads', 'instagram', 'linkedin' |
| source_url | VARCHAR(2048) | NOT NULL | 원본 URL |
| title | VARCHAR(500) | | 콘텐츠 제목 |
| raw_transcript | TEXT | | 원본 트랜스크립트/본문 |
| source_quality | VARCHAR(20) | NOT NULL, DEFAULT 'full' | 'full' / 'partial' / 'metadata_only' |
| published_at | TIMESTAMPTZ | | 원본 콘텐츠 게시일 |
| created_at | TIMESTAMPTZ | NOT NULL | |

**인덱스:** UNIQUE(user_id, source_url) — 사용자별 URL 중복 방지

### ENT-003: InsightSummary

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| content_item_id | UUID | FK → ContentItem, UNIQUE, NOT NULL | 1:1 관계 |
| user_id | UUID | FK → User, NOT NULL | 소유자 |
| title | VARCHAR(300) | NOT NULL | AI 생성 인사이트 제목 |
| summary_text | TEXT | NOT NULL | AI 요약 본문 |
| key_points | JSONB | NOT NULL, DEFAULT '[]' | 핵심 포인트 배열 |
| sentiment | VARCHAR(20) | | 'positive' / 'neutral' / 'negative' / 'mixed' |
| embedding | VECTOR(1536) | | OpenAI text-embedding-3-small. NULL 허용 (임베딩 실패 시) |
| created_at | TIMESTAMPTZ | NOT NULL | |

**인덱스:**
- HNSW(embedding) — 시맨틱 검색용 벡터 인덱스
- INDEX(user_id) — 사용자별 인사이트 조회

**참고:** embedding=NULL인 인사이트는 시맨틱 검색에서 제외되며, UI에서 "인덱싱 대기" 배지 표시

### ENT-004: Tag

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| name | VARCHAR(100) | UNIQUE, NOT NULL | 태그명 (AI 자동 생성) |
| category | VARCHAR(50) | | 태그 카테고리 (선택) |
| created_at | TIMESTAMPTZ | NOT NULL | |

### ENT-004.1: InsightTag (조인 테이블)

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| insight_id | UUID | FK → InsightSummary, NOT NULL | |
| tag_id | UUID | FK → Tag, NOT NULL | |

**인덱스:** PK(insight_id, tag_id)

### ENT-005: CollectionJob

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| user_id | UUID | FK → User, NOT NULL | |
| content_item_id | UUID | FK → ContentItem | NULL until content created |
| status | VARCHAR(20) | NOT NULL, DEFAULT 'pending' | 상태 머신 (아래 참조) |
| error_message | TEXT | | 실패 시 에러 메시지 |
| step_progress | VARCHAR(50) | | 현재 진행 단계 설명 (UI 표시용) |
| created_at | TIMESTAMPTZ | NOT NULL | |
| updated_at | TIMESTAMPTZ | NOT NULL | |

**상태 머신:**
```
  pending ──► fetching ──► summarizing ──► embedding ──► completed
     │            │              │              │
     └────────────┴──────────────┴──────────────┘
                          │
                          ▼
                       failed
```

| 상태 | 설명 | step_progress 예시 |
|------|------|-------------------|
| pending | 큐 대기 중 | "대기 중..." |
| fetching | YouTube 트랜스크립트 수집 중 | "트랜스크립트 가져오는 중..." |
| summarizing | Claude AI 요약 생성 중 | "AI 분석 중..." |
| embedding | OpenAI 임베딩 생성 중 | "인덱싱 중..." |
| completed | 전체 파이프라인 완료 | "완료" |
| failed | 특정 단계에서 실패 | "요약 생성 실패: {error}" |

### ENT-006: SharedInsight

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| insight_id | UUID | FK → InsightSummary, NOT NULL | |
| user_id | UUID | FK → User, NOT NULL | 공유한 사용자 |
| visibility | VARCHAR(10) | NOT NULL, DEFAULT 'public' | 'public' / 'private' |
| created_at | TIMESTAMPTZ | NOT NULL | |

**인덱스:** UNIQUE(insight_id, user_id) — 동일 인사이트 중복 공유 방지

### ENT-007: InsightLike

| 컬럼 | 타입 | 제약 | 설명 |
|------|------|------|------|
| id | UUID | PK | |
| shared_insight_id | UUID | FK → SharedInsight, NOT NULL | |
| user_id | UUID | FK → User, NOT NULL | 좋아요 누른 사용자 |
| created_at | TIMESTAMPTZ | NOT NULL | |

**인덱스:** UNIQUE(shared_insight_id, user_id) — 중복 좋아요 방지

---

## pgvector 설정

```sql
-- Neon에서 pgvector 확장 활성화
CREATE EXTENSION IF NOT EXISTS vector;

-- HNSW 인덱스 (데이터 <10K 시 최적)
CREATE INDEX idx_insight_embedding ON insight_summaries
  USING hnsw (embedding vector_cosine_ops)
  WITH (m = 16, ef_construction = 64);
```

## Alembic 마이그레이션 노트

- 초기 마이그레이션: 위 전체 스키마 1회 생성
- pgvector 확장은 마이그레이션 최상단에 `CREATE EXTENSION IF NOT EXISTS vector`
- 프로덕션 배포: Docker entrypoint에서 `alembic upgrade head` 자동 실행
