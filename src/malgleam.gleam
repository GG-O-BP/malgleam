//// malgleam (맑을림) — 기상청 Open API 3종의 타입 안전 Gleam 래퍼.
////
//// ## 모듈 구성
////
//// - `malgleam/short_term` — 단기예보 4개 엔드포인트
//// - `malgleam/mid_term` — 중기예보 4개 엔드포인트
//// - `malgleam/living_index` — 생활기상지수 4개 엔드포인트
//// - `malgleam/location` — 위치 타입 + 좌표 변환 + 도시 상수
//// - `malgleam/region` — 중기예보 지역 코드 상수
//// - `malgleam/area` — 생활기상지수 지점 코드 상수
//// - `malgleam/weather` — 기상 응답 타입 (하늘상태, 강수형태, 풍향 등)
//// - `malgleam/error` — API 에러 타입

/// 라이브러리 버전.
pub const version = "1.0.0"
