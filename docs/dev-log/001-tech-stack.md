# ADR-001: 기술 스택 선정

- **상태:** 승인
- **일자:** 2026-04-07
- **결정자:** woosung

---

## 맥락

FeedLens는 4개 소셜 플랫폼(YouTube, Threads, Instagram, LinkedIn) 콘텐츠를 자동 수집하고 AI로 요약/태깅한 뒤 개인 대시보드 + 커뮤니티로 공유하는 플랫폼이다. MVP는 YouTube 1개 플랫폼으로 E2E 파이프라인을 완성한다.

해커톤/사내 프로젝트로 1인 개발 (Ralph Loop 자율 구현).

## 결정

| 영역 | 기술 | 이유 |
|------|------|------|
| **Frontend** | Next.js 16 + Tailwind CSS + shadcn/ui v4 | App Router, RSC, 빠른 UI 구성 |
| **Backend** | FastAPI (100% Async) | Python AI 생태계 직접 활용, 비동기 성능 |
| **ORM** | SQLAlchemy 2.0 + asyncpg | SQLModel 대신 직접 사용, async 완전 지원 |
| **Validation** | Pydantic V2 + pydantic-settings | FastAPI 네이티브 통합, SecretStr |
| **Database** | PostgreSQL on Neon + pgvector | 시맨틱 검색용 벡터 DB, Neon 서버리스 |
| **Auth** | Clerk | 소셜 로그인 즉시 지원, JWT 기반 |
| **AI 요약** | Google Gemini API (google-genai SDK) | 한국어 요약 품질 우수, YouTube API와 같은 GCP 프로젝트 관리 |
| **AI 임베딩** | OpenAI text-embedding-3-small (1536차원) | 안정적, 한국어 지원 |
| **Background Job** | arq + Redis | Python async 네이티브, 경량 |
| **패키지 관리** | uv (BE), pnpm (FE) | 빠른 설치 속도 |
| **배포** | Vercel (FE), GCP Cloud Run (BE), Neon (DB) | Git push 자동 배포 |
| **Redis 호스팅** | Upstash (프로덕션) / docker-compose (로컬) | arq 필수 인프라. 서버리스 Redis |

## 대안 검토

| 대안 | 기각 사유 |
|------|----------|
| Django + DRF | async 지원 미흡, AI SDK 통합 불편 |
| Supabase | pgvector 커스텀 제어 어려움 |
| Pinecone/Weaviate | 별도 벡터 DB 운영 부담, pgvector로 충분 |
| Celery | Python async 미지원, Redis 외 broker 필요 |
| SQLModel | async 지원이 SQLAlchemy 2.0 대비 불안정 |

## 결과

- FE/BE 분리 구조로 독립 배포 가능
- Python AI 생태계 (anthropic, openai SDK) 직접 활용
- pgvector로 별도 벡터 DB 없이 시맨틱 검색 구현
- arq + Redis로 15-30초 AI 처리를 비동기 실행
