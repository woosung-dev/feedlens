.PHONY: dev-backend dev-frontend db-up db-down db-migrate test-backend test-frontend

# 로컬 서비스
db-up:
	docker-compose up -d

db-down:
	docker-compose down

# 백엔드
dev-backend:
	cd backend && uv run uvicorn src.main:app --reload --port 8000

test-backend:
	cd backend && uv run pytest tests/ -v

lint-backend:
	cd backend && uv run ruff check src/

# 프론트엔드
dev-frontend:
	cd frontend && pnpm dev

test-frontend:
	cd frontend && pnpm test

lint-frontend:
	cd frontend && pnpm lint

# DB 마이그레이션
db-migrate:
	cd backend && uv run alembic upgrade head

db-revision:
	cd backend && uv run alembic revision --autogenerate -m "$(msg)"
