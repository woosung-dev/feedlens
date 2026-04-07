# FeedLens API 명세

- **버전:** 1.0
- **Base URL:** `/api/v1`
- **인증:** Clerk JWT (Authorization: Bearer {token})

---

## 엔드포인트 요약

| ID | Method | Path | 인증 | 설명 |
|----|--------|------|------|------|
| API-001 | POST | /collect | 필수 | YouTube URL 수집 요청 |
| API-002 | GET | /collect/{job_id} | 필수 | 수집 작업 상태 조회 |
| API-003 | GET | /insights | 필수 | 내 인사이트 목록 |
| API-004 | GET | /insights/{id} | 필수 | 인사이트 상세 |
| API-005 | DELETE | /insights/{id} | 필수 | 인사이트 삭제 |
| API-006 | GET | /search | 필수 | 시맨틱 검색 |
| API-007 | POST | /insights/{id}/share | 필수 | 인사이트 공유 |
| API-008 | POST | /insights/{id}/like | 필수 | 좋아요 토글 |
| API-009 | GET | /community/trending | 선택 | 트렌딩 인사이트 (미인증 접근 가능) |
| — | GET | /health | 없음 | 헬스체크 |

---

## API-001: 콘텐츠 수집 요청

`POST /api/v1/collect`

**인증:** 필수

**Request:**
```json
{
  "url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
}
```

**Validation:**
- URL 형식 검증 (Pydantic HttpUrl)
- 화이트리스트: `youtube.com`, `youtu.be`, `www.youtube.com`, `m.youtube.com`만 허용 (SSRF 방지)
- 비YouTube URL → 422

**Rate Limit:** 사용자당 일일 20개. 초과 시 429 반환.
```json
// 429 Response
{
  "detail": "일일 수집 한도(20개)를 초과했습니다. 내일 다시 시도해주세요.",
  "daily_limit": 20,
  "used": 20,
  "reset_at": "2026-04-08T00:00:00Z"
}
```

**중복 URL 처리:**
- 동일 사용자 + 동일 URL: 기존 인사이트 반환 (idempotent)
- 동일 URL이 `processing` 상태: 기존 job_id 반환 (새 job 생성 안 함)

**Response:** `202 Accepted`
```json
{
  "job_id": "uuid",
  "status": "pending",
  "step_progress": "대기 중..."
}
```

**에러:**
| 코드 | 상황 |
|------|------|
| 422 | 잘못된 URL 형식, 비YouTube URL |
| 429 | 일일 수집 한도 초과 |
| 409 | 이미 수집 완료된 URL (기존 인사이트 ID 함께 반환) |

---

## API-002: 수집 작업 상태 조회

`GET /api/v1/collect/{job_id}`

**인증:** 필수 (본인 작업만 조회 가능)

**Response:** `200 OK`
```json
{
  "job_id": "uuid",
  "status": "summarizing",
  "step_progress": "AI 분석 중...",
  "insight_id": null,
  "error_message": null,
  "created_at": "2026-04-07T10:00:00Z"
}
```

완료 시:
```json
{
  "job_id": "uuid",
  "status": "completed",
  "step_progress": "완료",
  "insight_id": "uuid",
  "error_message": null
}
```

실패 시:
```json
{
  "job_id": "uuid",
  "status": "failed",
  "step_progress": "요약 생성 실패",
  "insight_id": null,
  "error_message": "Claude API 타임아웃 (3회 재시도 후 실패)"
}
```

---

## API-003: 내 인사이트 목록

`GET /api/v1/insights?page=1&size=20`

**인증:** 필수 (user_id 스코핑)

**Query Params:**
| 파라미터 | 타입 | 기본값 | 설명 |
|---------|------|--------|------|
| page | int | 1 | 페이지 번호 |
| size | int | 20 | 페이지 크기 (max 100) |
| tag | string | — | 태그 필터 (선택) |

**Response:** `200 OK`
```json
{
  "items": [
    {
      "id": "uuid",
      "title": "시스템 디자인 면접 핵심 정리",
      "summary_text": "...",
      "key_points": ["확장성", "캐싱", "로드밸런싱"],
      "sentiment": "positive",
      "tags": [{"id": "uuid", "name": "시스템디자인"}],
      "source_url": "https://youtube.com/watch?v=...",
      "source_quality": "full",
      "has_embedding": true,
      "platform": "youtube",
      "created_at": "2026-04-07T10:05:00Z"
    }
  ],
  "total": 42,
  "page": 1,
  "size": 20,
  "pages": 3
}
```

---

## API-004: 인사이트 상세

`GET /api/v1/insights/{id}`

**인증:** 필수 (본인 인사이트만)

**Response:** `200 OK` — API-003 항목 + raw_transcript 포함

---

## API-005: 인사이트 삭제

`DELETE /api/v1/insights/{id}`

**인증:** 필수 (본인 인사이트만)

**Response:** `204 No Content`

---

## API-006: 시맨틱 검색

`GET /api/v1/search?q=백엔드+확장&limit=10`

**인증:** 필수 (본인 인사이트 범위 내)

**Query Params:**
| 파라미터 | 타입 | 기본값 | 설명 |
|---------|------|--------|------|
| q | string | 필수 | 검색 쿼리 |
| limit | int | 10 | 결과 수 (max 50) |

**동작:**
1. 쿼리를 OpenAI embedding으로 변환
2. pgvector cosine similarity로 검색 (embedding IS NOT NULL인 인사이트만)
3. 유사도 기준 내림차순 반환

**Response:** `200 OK`
```json
{
  "query": "백엔드 확장",
  "results": [
    {
      "id": "uuid",
      "title": "시스템 디자인 면접 핵심 정리",
      "summary_text": "...",
      "similarity": 0.89,
      "tags": [...],
      "source_url": "..."
    }
  ]
}
```

---

## API-007: 인사이트 공유

`POST /api/v1/insights/{id}/share`

**인증:** 필수

**Request:**
```json
{
  "visibility": "public"
}
```

**Response:** `201 Created`
```json
{
  "shared_insight_id": "uuid",
  "visibility": "public"
}
```

---

## API-008: 좋아요 토글

`POST /api/v1/insights/{id}/like`

**인증:** 필수

**동작:** 좋아요가 없으면 추가, 있으면 제거 (토글)

**Response:** `200 OK`
```json
{
  "liked": true,
  "like_count": 7
}
```

---

## API-009: 커뮤니티 트렌딩

`GET /api/v1/community/trending?page=1&size=10`

**인증:** 선택 (미인증 시 읽기 전용)

**동작:** 최근 7일 내 좋아요 수 내림차순 정렬

**Response:** `200 OK`
```json
{
  "items": [
    {
      "shared_insight_id": "uuid",
      "title": "...",
      "summary_text": "...",
      "tags": [...],
      "source_url": "...",
      "author_display_name": "woosung",
      "like_count": 15,
      "liked_by_me": false,
      "shared_at": "2026-04-05T09:00:00Z"
    }
  ],
  "total": 50,
  "page": 1,
  "size": 10,
  "pages": 5
}
```

---

## 공통 에러 응답

```json
{
  "detail": "에러 메시지"
}
```

| 코드 | 설명 |
|------|------|
| 401 | 인증 실패 (JWT 만료, 잘못된 서명) |
| 403 | 권한 없음 (다른 사용자의 리소스) |
| 404 | 리소스 없음 |
| 422 | 입력 검증 실패 |
| 429 | Rate limit 초과 |
| 500 | 서버 내부 오류 |

## 공통 헤더

| 헤더 | 설명 |
|------|------|
| X-Request-Id | 요청 추적 ID (structlog과 연동) |
| X-RateLimit-Limit | 일일 수집 한도 (20) |
| X-RateLimit-Remaining | 남은 수집 횟수 |
| X-RateLimit-Reset | 리셋 시간 (ISO 8601) |
