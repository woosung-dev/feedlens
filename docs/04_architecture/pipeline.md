# FeedLens 수집 파이프라인 아키텍처

- **버전:** 1.0
- **일자:** 2026-04-07

---

## 시스템 전체 아키텍처

```
  ┌─────────────────────────┐
  │   Client (Next.js 16)   │
  │   Vercel 배포            │
  └────────┬────────────────┘
           │ HTTPS
           ▼
  ┌─────────────────────────┐       ┌──────────────┐
  │   FastAPI Backend       │◄──────│  Clerk       │
  │   GCP Cloud Run         │  JWT  │  (인증)       │
  │                         │       └──────────────┘
  │   /api/v1/collect  ─────┼──► arq 큐 (Redis)
  │   /api/v1/insights      │
  │   /api/v1/search        │       ┌──────────────┐
  │   /api/v1/community     │       │  arq Worker  │
  │   /health               │       │  (Cloud Run) │
  └────────┬────────────────┘       └──────┬───────┘
           │                               │
           ▼                               ▼
  ┌─────────────────────────┐   ┌──────────────────┐
  │  PostgreSQL (Neon)      │   │  External APIs   │
  │  + pgvector 확장        │   │  ├ YouTube API   │
  │                         │   │  ├ Claude API    │
  └─────────────────────────┘   │  └ OpenAI API    │
                                └──────────────────┘
  ┌─────────────────────────┐
  │  Redis (Upstash)        │
  │  arq 작업 큐             │
  └─────────────────────────┘
```

---

## 수집 파이프라인 데이터 흐름

```
  Client                    FastAPI                   arq Worker
  ──────                    ───────                   ──────────
     │                         │                          │
     │ POST /collect {url}     │                          │
     │────────────────────────►│                          │
     │                         │                          │
     │                    ┌────┴────┐                     │
     │                    │ 검증    │                     │
     │                    │ 1. URL 화이트리스트            │
     │                    │ 2. 중복 URL 확인              │
     │                    │ 3. rate limit 확인            │
     │                    │ 4. CollectionJob 생성         │
     │                    │    (status=pending)           │
     │                    └────┬────┘                     │
     │                         │                          │
     │  202 {job_id}           │   enqueue(job_id)        │
     │◄────────────────────────│─────────────────────────►│
     │                         │                          │
     │                         │                     ┌────┴────┐
     │ GET /collect/{job_id}   │                     │ FETCH   │
     │────────────────────────►│                     │ (10s)   │
     │ {status: "fetching"}    │                     │ YouTube │
     │◄────────────────────────│                     │ API +   │
     │                         │                     │ transcript│
     │                         │                     └────┬────┘
     │                         │                          │
     │ GET /collect/{job_id}   │                     ┌────┴────┐
     │────────────────────────►│                     │SUMMARIZE│
     │ {status: "summarizing"} │                     │ (15s)   │
     │◄────────────────────────│                     │ Claude  │
     │                         │                     │ API     │
     │                         │                     │ retry x3│
     │                         │                     └────┬────┘
     │                         │                          │
     │                         │                     ┌────┴────┐
     │                         │                     │ EMBED   │
     │                         │                     │ (5s)    │
     │                         │                     │ OpenAI  │
     │                         │                     └────┬────┘
     │                         │                          │
     │ GET /collect/{job_id}   │                     ┌────┴────┐
     │────────────────────────►│                     │COMPLETE │
     │ {status: "completed",   │                     │ DB 저장  │
     │  insight_id: "uuid"}    │                     │ + commit │
     │◄────────────────────────│                     └─────────┘
```

---

## 단계별 타임아웃 및 에러 처리

| 단계 | 타임아웃 | 재시도 | 실패 시 |
|------|---------|--------|---------|
| fetching (YouTube) | 10초 | 0회 | status=failed, 에러 메시지 저장 |
| summarizing (Gemini) | 15초 | 3회 (exponential backoff) | status=failed, 에러 메시지 저장 |
| embedding (OpenAI) | 5초 | 1회 | 요약은 저장, embedding=NULL (degraded) |

**embedding 실패는 soft failure:** 인사이트는 저장되지만 시맨틱 검색에서 제외. UI에서 "인덱싱 대기" 배지 표시.

---

## 에러 핸들링 전략

### YouTube 관련

| 에러 | 대응 |
|------|------|
| 트랜스크립트 없음 | description + 메타데이터로 부분 요약. source_quality='partial' |
| 비공개/삭제 영상 | 즉시 failed. "영상에 접근할 수 없습니다" |
| 연령/지역 제한 | 즉시 failed. "제한된 영상입니다" |
| API quota 초과 | 즉시 failed. "YouTube API 한도 초과. 잠시 후 다시 시도해주세요" |
| Shorts/Playlist/Live URL | 현재 미지원. "일반 YouTube 영상 URL만 지원합니다" |

### Gemini API 관련

| 에러 | 대응 |
|------|------|
| 타임아웃 | 3회 재시도 (1s, 2s, 4s backoff) 후 failed |
| Rate limit (429) | backoff 후 재시도 |
| JSON 파싱 실패 | 원본 텍스트에서 재파싱 시도 1회 후 failed |
| 안전 필터 차단 (SAFETY) | failed. "AI가 해당 콘텐츠를 처리할 수 없습니다" |
| 빈 응답 | failed. "AI 응답이 비어있습니다" |

### 프롬프트 인젝션 방지

트랜스크립트는 사용자 입력으로 취급. 시스템 인스트럭션과 분리:
```python
from google import genai

client = genai.Client(api_key=settings.gemini_api_key.get_secret_value())
response = await client.aio.models.generate_content(
    model="gemini-2.5-flash",
    contents=f"<transcript>\n{transcript}\n</transcript>",  # 사용자 입력 격리
    config=genai.types.GenerateContentConfig(
        system_instruction=SYSTEM_PROMPT,  # 고정
        response_mime_type="application/json",
    ),
)
```

---

## CORS 설정

```python
# backend/src/core/config.py
class Settings(BaseSettings):
    allowed_origins: list[str] = ["http://localhost:3000"]
    # .env에서 쉼표 구분: ALLOWED_ORIGINS=http://localhost:3000,https://feedlens.vercel.app
```

```python
# backend/src/main.py
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    ...
)
```

---

## 로깅 아키텍처

### structlog 설정

```python
# backend/src/common/logging.py
import structlog

structlog.configure(
    processors=[
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.add_log_level,
        structlog.processors.JSONRenderer(),
    ],
)
```

### request_id 미들웨어

```python
# 모든 요청에 UUID request_id 부여
# 로그, 에러 응답, arq 작업에 전파
# Response Header: X-Request-Id
```

---

## 배포 인프라

| 서비스 | 호스팅 | 용도 |
|--------|--------|------|
| Frontend | Vercel | Next.js 16 SSR/SSG |
| Backend API | GCP Cloud Run | FastAPI (Docker) |
| Background Worker | GCP Cloud Run (별도 서비스) | arq worker |
| Database | Neon PostgreSQL | pgvector 확장 포함 |
| Redis | Upstash (프로덕션) / docker-compose (로컬) | arq 작업 큐 |
| Auth | Clerk | JWT 발급/검증 |

### docker-compose.yml (로컬 개발)

```yaml
services:
  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
  # PostgreSQL은 Neon 직접 연결 (로컬에서도)
```

### 환경변수 (.env.example)

```
# 앱
APP_NAME=FeedLens API
DEBUG=false
ALLOWED_ORIGINS=http://localhost:3000

# DB
DATABASE_URL=postgresql+asyncpg://...

# Auth
CLERK_SECRET_KEY=sk_...

# AI
GEMINI_API_KEY=AIza...
OPENAI_API_KEY=sk-...

# Redis
REDIS_URL=redis://localhost:6379

# YouTube
YOUTUBE_API_KEY=AIza...

# 암호화
ENCRYPTION_KEY=...
```
