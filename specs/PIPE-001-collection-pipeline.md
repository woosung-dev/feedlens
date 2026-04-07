# PIPE-001: 콘텐츠 수집 파이프라인

> docs/04_architecture/pipeline.md 기반 구현 명세

## 개요

YouTube URL 입력 → arq 비동기 처리 → AI 요약 + 임베딩 → DB 저장

## 상태 머신

```
pending → fetching → summarizing → embedding → completed
   │          │           │            │
   └──────────┴───────────┴────────────┘ → failed
```

## 구현 파일

| 파일 | 역할 |
|------|------|
| `backend/src/platforms/adapters/youtube.py` | YouTube transcript/metadata 수집 |
| `backend/src/ai/summarizer.py` | Claude AI 요약 |
| `backend/src/ai/embedder.py` | OpenAI 임베딩 |
| `backend/src/collection/worker.py` | arq 워커 (파이프라인 오케스트레이션) |
| `backend/src/collection/router.py` | POST /collect, GET /collect/{job_id} |
| `backend/src/collection/service.py` | 비즈니스 로직 (중복, rate limit) |
| `backend/src/collection/repository.py` | DB 접근 |

## 타임아웃

- YouTube fetch: 10초
- Claude 요약: 15초 (3회 재시도, exponential backoff)
- OpenAI 임베딩: 5초 (1회 재시도, soft failure → embedding=null)

## URL 검증

- 화이트리스트: `youtube.com`, `youtu.be`, `www.youtube.com`, `m.youtube.com`
- Shorts, Playlist, Live URL: 미지원 → 422 에러

## Rate Limit

- 사용자당 일일 20개
- `User.daily_collection_count` + `User.last_collection_reset` 기반
- 초과 시 429 + 리셋 시간 안내

## 중복 처리

- 동일 사용자 + 동일 URL (UNIQUE 인덱스)
- 이미 완료: 409 + 기존 insight_id 반환
- processing 중: 기존 job_id 반환 (새 job 생성 안 함)
