# fix_plan.md — Sprint 1

## Phase 1: 기반 코드 (config, logging, DB 모델)

- [ ] `backend/src/core/config.py` — ALLOWED_ORIGINS 환경변수 추가 (list[str]), CORS 동적 설정. 테스트: `backend/tests/core/test_config.py` (기본값, 환경변수 파싱 2케이스)
- [ ] `backend/src/common/logging.py` — structlog 설정 + request_id 미들웨어 (FastAPI Middleware). 모든 로그에 request_id 자동 전파. 테스트: `backend/tests/common/test_logging.py` (request_id 생성, 로그 포맷 2케이스)
- [ ] `backend/src/main.py` — CORS allow_origins를 settings.allowed_origins로 교체 + logging 미들웨어 등록 + health에 DB/Redis 연결 확인 추가. 테스트: `backend/tests/test_main.py` (health 엔드포인트 200 반환)
- [ ] `backend/src/users/models.py` + `backend/src/users/schemas.py` — User 모델 (id, clerk_id, email, display_name, daily_collection_count, last_collection_reset, created_at, updated_at). Pydantic V2 스키마 (UserResponse, UserCreate). docs/02_domain/erd.md ENT-001 참조. 테스트: `backend/tests/users/test_models.py` (모델 생성, 필드 검증 2케이스)
- [ ] `backend/src/content/models.py` + `backend/src/content/schemas.py` — ContentItem 모델 (source_quality enum 포함) + Tag 모델 + InsightTag 조인 테이블. docs/02_domain/erd.md ENT-002,004,004.1 참조. 테스트: `backend/tests/content/test_models.py` (모델 생성, source_quality enum 검증 2케이스)
- [ ] `backend/src/insights/models.py` + `backend/src/insights/schemas.py` — InsightSummary 모델 (embedding VECTOR(1536), key_points JSONB) + SharedInsight + InsightLike. docs/02_domain/erd.md ENT-003,006,007 참조. 테스트: `backend/tests/insights/test_models.py` (모델 생성, UNIQUE 제약 검증 2케이스)
- [ ] `backend/src/collection/models.py` + `backend/src/collection/schemas.py` — CollectionJob 모델 (status enum: pending|fetching|summarizing|embedding|completed|failed, step_progress, error_message). docs/02_domain/erd.md ENT-005 참조. 테스트: `backend/tests/collection/test_models.py` (모델 생성, 상태 전이 검증 3케이스)
- [ ] Alembic 초기화 + 마이그레이션 생성. `alembic init`, `env.py`에 async 설정, pgvector 확장 활성화 포함. 마이그레이션 파일에 모든 테이블 + 인덱스 (HNSW, UNIQUE) 생성. 테스트: `alembic upgrade head` 성공 확인

## Phase 2: 인증

- [ ] `backend/src/auth/dependencies.py` — Clerk JWT 검증 미들웨어 (get_current_user). JWKS 자동 갱신. Authorization 헤더에서 Bearer 토큰 추출 → Clerk SDK로 검증 → user dict 반환. 테스트: `backend/tests/auth/test_dependencies.py` (유효 토큰 성공, 만료 토큰 401, 잘못된 서명 401 — 3케이스, mock Clerk)
- [ ] `backend/src/users/repository.py` + `backend/src/users/service.py` + `backend/src/users/dependencies.py` — User sync: Clerk에서 인증된 사용자가 DB에 없으면 자동 생성 (upsert by clerk_id). Router/Service/Repository 패턴 (.ai/rules/backend.md 참조). 테스트: `backend/tests/users/test_service.py` (신규 사용자 생성, 기존 사용자 반환 2케이스)

## Phase 3: 수집 파이프라인 (핵심 E2E)

- [ ] `backend/src/platforms/adapters/youtube.py` — YouTubeAdapter (ContentSource 인터페이스 구현). youtube-transcript-api로 트랜스크립트 가져오기 + YouTube Data API v3로 메타데이터 (제목, 게시일). URL 화이트리스트 검증 (youtube.com/youtu.be만). 트랜스크립트 없으면 description fallback (source_quality='partial'). 타임아웃 10초. specs/PIPE-001 참조. 테스트: `backend/tests/platforms/test_youtube.py` (정상 URL 성공, 비YouTube URL 422, 트랜스크립트 없음 fallback, 타임아웃 — 4케이스, mock API)
- [ ] `backend/src/ai/summarizer.py` — GeminiSummarizer. google-genai SDK async 호출 (client.aio.models.generate_content). 모델: gemini-2.5-flash. system_instruction + 트랜스크립트 격리 (`<transcript>` 태그). response_mime_type="application/json"으로 구조화 출력. 응답에서 title, summary_text, key_points[], sentiment, tags[] 추출. 프롬프트는 `backend/src/common/prompts.py`에 상수 정의. 3회 재시도 (exponential backoff), 타임아웃 15초. specs/PIPE-001 참조. 테스트: `backend/tests/ai/test_summarizer.py` (정상 응답 파싱, JSON 실패, 타임아웃 재시도, 안전 필터 차단 — 4케이스, mock API)
- [ ] `backend/src/common/prompts.py` — SUMMARIZE_SYSTEM_INSTRUCTION, SUMMARIZE_USER_TEMPLATE 상수 정의. Gemini system_instruction용. 프롬프트 인젝션 방지 패턴 적용. 테스트 불필요 (상수 파일)
- [ ] `backend/src/ai/embedder.py` — OpenAIEmbedder. openai SDK async 호출. text-embedding-3-small 모델, 1536차원. 타임아웃 5초, 1회 재시도. 실패 시 None 반환 (soft failure). 테스트: `backend/tests/ai/test_embedder.py` (정상 임베딩 반환, API 실패 시 None, 토큰 초과 — 3케이스, mock API)
- [ ] `backend/src/collection/worker.py` — arq 워커 함수 (collect_and_process). CollectionJob 상태 머신 전이: pending→fetching→summarizing→embedding→completed. 각 단계에서 DB status 업데이트. 실패 시 status=failed + error_message 저장. specs/PIPE-001 참조. 테스트: `backend/tests/collection/test_worker.py` (전체 파이프라인 성공, fetch 실패, summarize 실패, embed soft failure — 4케이스, mock 외부 서비스)
- [ ] `backend/src/collection/repository.py` + `backend/src/collection/service.py` + `backend/src/collection/dependencies.py` — CollectionService: 중복 URL 확인 (idempotent), processing 중 동일 URL 기존 job 반환, per-user rate limit (일일 20개). Router/Service/Repository 패턴. 테스트: `backend/tests/collection/test_service.py` (신규 수집 성공, 중복 URL idempotent, processing 중 기존 job, rate limit 초과 429 — 4케이스)
- [ ] `backend/src/collection/router.py` — POST /api/v1/collect (202) + GET /api/v1/collect/{job_id}. docs/03_api/endpoints.md API-001,002 참조. 테스트: `backend/tests/collection/test_router.py` (수집 요청 202, 상태 조회 200, 잘못된 URL 422 — 3케이스, httpx AsyncClient)

## Phase 4: 인사이트 API

- [ ] `backend/src/insights/repository.py` + `backend/src/insights/service.py` + `backend/src/insights/dependencies.py` — InsightService: CRUD (user_id 스코핑) + pgvector 시맨틱 검색 (cosine similarity, HNSW 인덱스, embedding IS NOT NULL 필터). tag 필터. 페이지네이션 (common/pagination.py 재사용). 테스트: `backend/tests/insights/test_service.py` (인사이트 생성/조회/삭제, 시맨틱 검색 결과 정렬 — 4케이스)
- [ ] `backend/src/insights/router.py` — GET /api/v1/insights, GET /api/v1/insights/{id}, DELETE /api/v1/insights/{id}, GET /api/v1/search. docs/03_api/endpoints.md API-003,004,005,006 참조. 테스트: `backend/tests/insights/test_router.py` (목록 200, 상세 200, 삭제 204, 검색 200, 다른 사용자 403 — 5케이스)

## Phase 5: 커뮤니티 API

- [ ] `backend/src/insights/community_service.py` + `backend/src/insights/community_repository.py` — 공유 (visibility 변경), 좋아요 토글 (UNIQUE 제약으로 중복 방지), 트렌딩 조회 (최근 7일 좋아요 수 내림차순). 테스트: `backend/tests/insights/test_community_service.py` (공유 성공, 좋아요 토글, 트렌딩 정렬 — 3케이스)
- [ ] `backend/src/insights/community_router.py` — POST /api/v1/insights/{id}/share, POST /api/v1/insights/{id}/like, GET /api/v1/community/trending. docs/03_api/endpoints.md API-007,008,009 참조. 트렌딩은 미인증 접근 허용. 테스트: `backend/tests/insights/test_community_router.py` (공유 201, 좋아요 토글 200, 트렌딩 미인증 200 — 3케이스)

## Phase 6: 시드 데이터

- [ ] `backend/scripts/seed.py` — 10명 더미 유저 + 각 8-10개 YouTube 인사이트 생성. 사전 계산된 고정 임베딩 사용 (비결정적 문제 방지). 검색 데모 페어 3개 포함 ("백엔드 확장"→"시스템 디자인", "스타트업 조언"→"YC 강연", "AI 활용법"→"GPT 빌딩"). 좋아요 시드 데이터 (트렌딩 데모용). 테스트: `backend/tests/test_seed.py` (스크립트 실행 후 데이터 수 검증, 검색 페어 유사도 검증 — 2케이스)

## Phase 7: 프론트엔드 기반

- [ ] `frontend/src/features/insights/types.ts` — InsightResponse, InsightDetailResponse, SearchResponse, CollectionJobResponse, TrendingInsightResponse 타입 정의. docs/03_api/endpoints.md 응답 스키마 1:1 대응
- [ ] `frontend/src/features/insights/api.ts` — API 클라이언트 함수 (getInsights, getInsight, searchInsights, deleteInsight) + React Query Key Factory. api-client.ts 재사용
- [ ] `frontend/src/features/insights/hooks.ts` — useInsights, useInsight, useSearchInsights, useDeleteInsight React Query 래핑 훅. query-provider.tsx 재사용
- [ ] `frontend/src/features/collection/types.ts` — CollectRequest, CollectResponse, JobStatusResponse 타입 정의
- [ ] `frontend/src/features/collection/api.ts` + `frontend/src/features/collection/hooks.ts` — collectUrl, getJobStatus API 함수 + useCollect, useJobStatus (polling 2초 간격) 훅
- [ ] `frontend/src/features/community/types.ts` + `frontend/src/features/community/api.ts` + `frontend/src/features/community/hooks.ts` — shareInsight, toggleLike, getTrending API + 훅

## Phase 8: 프론트엔드 화면 (DESIGN.md + ui-ux-pro-max 적용)

> 모든 컴포넌트는 DESIGN.md 디자인 토큰 사용. docs/01_requirements/states-matrix.md 상태별 UI 적용.
> shadcn/ui v4 컴포넌트 우선 사용. Lucide 아이콘. Plus Jakarta Sans 폰트.

- [ ] `frontend/src/features/collection/components/CollectForm.tsx` — URL 입력 폼 + 4단계 stepper 진행 표시. URL 화이트리스트 클라이언트 검증. 제출 후 polling으로 상태 업데이트. DESIGN.md "수집 진행 표시" 패턴 적용. specs/SCR-001 참조
- [ ] `frontend/src/features/insights/components/InsightCard.tsx` — 인사이트 카드 (제목, 요약 3줄+더보기, 태그 칩, sentiment 아이콘+텍스트, 날짜, source_quality 캡션, embedding=null 배지). DESIGN.md "인사이트 카드 컴포넌트" 참조. key_points 접이식 아코디언
- [ ] `frontend/src/features/insights/components/InsightList.tsx` — 인사이트 카드 그리드 (반응형 3→2→1열) + 페이지네이션 + 태그 필터. states-matrix.md 대시보드 상태 적용 (Empty/Loading/Error)
- [ ] `frontend/src/app/(dashboard)/page.tsx` — 대시보드 메인. 첫 방문=Empty State+CTA, 재방문=InsightList+CollectForm. specs/SCR-001 참조. 반응형 레이아웃 (DESIGN.md breakpoints)
- [ ] `frontend/src/app/(dashboard)/search/page.tsx` — 시맨틱 검색. 검색바 (debounced) + 결과 목록 (유사도 표시) + states-matrix.md 검색 상태 적용. 결과 0개: 다른 키워드 제안
- [ ] `frontend/src/app/(dashboard)/insights/[id]/page.tsx` — 인사이트 상세. 전체 요약 + key_points + 태그 + 원본 트랜스크립트 (접이식) + 공유/좋아요 버튼. states-matrix.md 상세 상태 적용
- [ ] `frontend/src/features/community/components/TrendingFeed.tsx` — 트렌딩 인사이트 카드 목록. 좋아요 토글 (optimistic update). 좋아요 수 표시. 작성자 이름. states-matrix.md 트렌딩 상태 적용
- [ ] `frontend/src/app/(dashboard)/community/page.tsx` — 커뮤니티 트렌딩 페이지. TrendingFeed 렌더링. 미인증 접근 허용 (로그인 CTA 표시)
- [ ] `frontend/src/components/layout/Sidebar.tsx` + `frontend/src/components/layout/BottomNav.tsx` — 사이드바 (데스크톱) + 하단 탭바 (모바일). DESIGN.md 네비게이션 모델 참조. 현재 위치 하이라이트. Lucide 아이콘 + 텍스트 라벨
