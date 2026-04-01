//// 생활기상지수 지점코드 및 체감온도 요청코드.
//// 행정구역코드 기반 17개 시·도 상수를 제공한다.

// ---------------------------------------------------------------------------
// AreaCode — 생활기상지수 지점코드
// ---------------------------------------------------------------------------

/// 생활기상지수 지점코드 (행정구역코드).
pub opaque type AreaCode {
  AreaCode(code: String)
}

/// AreaCode를 API 요청용 문자열로 변환한다.
pub fn area_code_to_string(code: AreaCode) -> String {
  code.code
}

pub const seoul = AreaCode(code: "1100000000")

pub const busan = AreaCode(code: "2600000000")

pub const daegu = AreaCode(code: "2700000000")

pub const incheon = AreaCode(code: "2800000000")

pub const gwangju = AreaCode(code: "2900000000")

pub const daejeon = AreaCode(code: "3000000000")

pub const ulsan = AreaCode(code: "3100000000")

pub const sejong = AreaCode(code: "3611000000")

pub const gyeonggi = AreaCode(code: "4100000000")

pub const gangwon = AreaCode(code: "4200000000")

pub const chungbuk = AreaCode(code: "4300000000")

pub const chungnam = AreaCode(code: "4400000000")

pub const jeonbuk = AreaCode(code: "4500000000")

pub const jeonnam = AreaCode(code: "4600000000")

pub const gyeongbuk = AreaCode(code: "4700000000")

pub const gyeongnam = AreaCode(code: "4800000000")

pub const jeju = AreaCode(code: "5000000000")

// ---------------------------------------------------------------------------
// RequestCode — 체감온도(여름철) 서비스대상 요청코드
// ---------------------------------------------------------------------------

/// 체감온도(여름철) 서비스대상.
pub type RequestCode {
  /// A41 — 노인
  Elderly
  /// A42 — 어린이
  Children
  /// A44 — 농촌
  Rural
  /// A45 — 비닐하우스
  Greenhouse
  /// A46 — 취약거주환경
  Vulnerable
  /// A47 — 도로
  Road
  /// A48 — 건설현장
  Construction
  /// A49 — 조선소
  Shipyard
}

/// RequestCode를 API 요청용 문자열("A41"~"A49")로 변환한다.
pub fn request_code_to_string(code: RequestCode) -> String {
  case code {
    Elderly -> "A41"
    Children -> "A42"
    Rural -> "A44"
    Greenhouse -> "A45"
    Vulnerable -> "A46"
    Road -> "A47"
    Construction -> "A48"
    Shipyard -> "A49"
  }
}
