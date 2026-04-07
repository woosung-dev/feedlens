# SCR-001: 대시보드 화면

> docs/01_requirements/states-matrix.md + DESIGN.md 참조

## 화면 구조

### 첫 방문 (인사이트 0개)
- Empty State: 일러스트 + "첫 인사이트를 수집해보세요" + URL 입력 CTA
- DESIGN.md Empty State 패턴 적용

### 재방문 (인사이트 1개+)
- 상단: "URL 수집" 버튼 (sticky, 모바일: FAB)
- 인사이트 카드 그리드 (3열→2열→1열)
- 페이지네이션 (page/size 쿼리)
- 태그 필터 (선택)

## 인사이트 카드

- DESIGN.md "인사이트 카드 컴포넌트" 참조
- 필드: 제목, 요약(3줄+더보기), 태그 칩, sentiment 아이콘+텍스트, 날짜
- source_quality=partial → "부분 요약" 캡션
- embedding=null → "인덱싱 대기" 배지 (warning)

## URL 수집 플로우

1. "URL 수집" 클릭 → 인라인 입력 폼 노출
2. URL 붙여넣기 → 즉시 validation
3. 제출 → 202 → 4단계 stepper 표시
4. polling (2초 간격) → 상태 업데이트
5. 완료 → 인사이트 카드로 전환 (성공 토스트)
6. 실패 → 에러 메시지 + 재시도 버튼

## 반응형

- 데스크톱 (lg+): 사이드바 + 3열 카드 그리드
- 태블릿 (md): 사이드바 접힘 + 2열
- 모바일 (sm): 하단 탭바 + 1열 + FAB

## 접근성

- Tab 순서: URL 입력 → 카드 목록 → 페이지네이션
- 카드: 클릭 시 상세 이동 (keyboard: Enter)
- 수집 진행: aria-live="polite" 상태 업데이트
