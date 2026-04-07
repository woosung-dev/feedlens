# AGENT.md — FeedLens

## 빌드

### 백엔드
```bash
cd backend && uv run python -c "from src.main import app; print('OK')"
```

### 프론트엔드
```bash
cd frontend && pnpm build
```

## 테스트

### 백엔드
```bash
cd backend && uv run pytest tests/ -v
```

### 프론트엔드
```bash
cd frontend && pnpm test
```

## 린트

### 백엔드
```bash
cd backend && uv run ruff check src/
```

### 프론트엔드
```bash
cd frontend && pnpm lint
```

## 타입 체크

### 프론트엔드
```bash
cd frontend && pnpm tsc --noEmit
```

## 코딩 규칙
`.ai/rules/` 디렉토리의 모든 파일을 참조하세요.
