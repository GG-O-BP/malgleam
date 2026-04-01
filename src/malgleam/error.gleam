//// API 에러코드 및 라이브러리 에러 타입.
//// 기상청 Open API 3종이 공유하는 에러코드 체계를 Gleam variant로 제공한다.

/// 라이브러리 전체에서 사용하는 통합 에러 타입.
pub type ApiError {
  /// API가 resultCode != "00" 을 반환한 경우
  ApiServiceError(code: ErrorCode, message: String)
  /// JSON 파싱 또는 디코딩 실패
  JsonDecodeError(message: String)
  /// 예상치 못한 응답 구조
  UnexpectedResponse(body: String)
}

/// 기상청 Open API 에러코드 (01~99).
pub type ErrorCode {
  /// 01 — 어플리케이션 에러
  ApplicationError
  /// 02 — 데이터베이스 에러
  DbError
  /// 03 — 데이터없음 에러
  NoDataError
  /// 04 — HTTP 에러
  HttpError
  /// 05 — 서비스 연결실패 에러
  ServiceTimeOut
  /// 10 — 잘못된 요청 파라메터 에러
  InvalidRequestParameter
  /// 11 — 필수요청 파라메터가 없음
  NoMandatoryParameter
  /// 12 — 해당 오픈API서비스가 없거나 폐기됨
  NoOpenApiService
  /// 20 — 서비스 접근거부
  ServiceAccessDenied
  /// 21 — 일시적으로 사용할 수 없는 서비스 키
  DisabledServiceKey
  /// 22 — 서비스 요청제한횟수 초과에러
  RequestLimitExceeded
  /// 30 — 등록되지 않은 서비스키
  UnregisteredServiceKey
  /// 31 — 기한만료된 서비스키
  ExpiredServiceKey
  /// 32 — 등록되지 않은 IP
  UnregisteredIp
  /// 33 — 서명되지 않은 호출
  UnsignedCall
  /// 99 — 기타에러
  UnknownError
}

/// 에러코드 문자열("01"~"99")을 ErrorCode variant로 변환한다.
pub fn parse_error_code(code: String) -> ErrorCode {
  case code {
    "01" -> ApplicationError
    "02" -> DbError
    "03" -> NoDataError
    "04" -> HttpError
    "05" -> ServiceTimeOut
    "10" -> InvalidRequestParameter
    "11" -> NoMandatoryParameter
    "12" -> NoOpenApiService
    "20" -> ServiceAccessDenied
    "21" -> DisabledServiceKey
    "22" -> RequestLimitExceeded
    "30" -> UnregisteredServiceKey
    "31" -> ExpiredServiceKey
    "32" -> UnregisteredIp
    "33" -> UnsignedCall
    _ -> UnknownError
  }
}
