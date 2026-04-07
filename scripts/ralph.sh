#!/usr/bin/env bash
set -euo pipefail

# Ralph Loop 런처 — 안전장치 포함
# 사용법: ./scripts/ralph.sh [--max-iterations N] [--model MODEL]

MAX_ITERATIONS=50
MODEL="sonnet"
SLEEP_SECONDS=2

while [[ $# -gt 0 ]]; do
  case $1 in
    --max-iterations) MAX_ITERATIONS="$2"; shift 2 ;;
    --model) MODEL="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Pre-flight 체크
echo "=== Ralph Loop Pre-flight ==="

if [[ -n "$(git status --porcelain)" ]]; then
  echo "❌ Git에 uncommitted changes가 있습니다. 커밋 후 다시 실행하세요."
  exit 1
fi

if [[ ! -f "PROMPT.md" ]]; then
  echo "❌ PROMPT.md 파일이 없습니다."
  exit 1
fi

if [[ ! -f "fix_plan.md" ]]; then
  echo "❌ fix_plan.md 파일이 없습니다."
  exit 1
fi

echo "✅ Pre-flight 통과"
echo "   Max iterations: $MAX_ITERATIONS"
echo "   Model: $MODEL"
echo ""

# 루프 실행
for i in $(seq 1 "$MAX_ITERATIONS"); do
  echo "=== Ralph Loop: Iteration $i / $MAX_ITERATIONS ==="

  # RALPH_DONE 감지
  if [[ -f "RALPH_DONE" ]]; then
    echo "🎉 RALPH_DONE 감지 — 모든 작업 완료!"
    break
  fi

  # Claude Code 실행
  cat PROMPT.md | claude --print --model "$MODEL"

  echo ""
  echo "--- Iteration $i 완료. ${SLEEP_SECONDS}초 대기 ---"
  sleep "$SLEEP_SECONDS"
done

if [[ ! -f "RALPH_DONE" ]]; then
  echo "⚠️ 최대 반복 횟수($MAX_ITERATIONS)에 도달. fix_plan.md를 확인하세요."
fi
