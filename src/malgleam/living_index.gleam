//// 생활기상지수 조회서비스 (LivingWthrIdxServiceV2).
//// 동파가능지수, 자외선지수, 대기확산지수, 체감온도 4개 엔드포인트를 제공한다.

import gleam/dynamic/decode
import gleam/http/request.{type Request}
import gleam/http/response.{type Response}
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None}
import malgleam/area
import malgleam/error.{type ApiError}
import malgleam/internal

const base_host = "apis.data.go.kr"

const base_path = "/1360000/LivingWthrIdxServiceV2"

// ---------------------------------------------------------------------------
// 응답 타입
// ---------------------------------------------------------------------------

/// 시간별 예측값.
pub type HourlyValue {
  HourlyValue(hour: Int, value: Option(Int))
}

/// 동파가능지수. 등급: 25(낮음, -5℃ 이상), 50(보통), 75(높음), 100(매우높음, -15℃ 이하).
/// 서비스 기간: 11월~3월.
pub type FreezeIndex {
  FreezeIndex(
    code: String,
    area_no: String,
    date: String,
    /// h1~h78, 1시간 간격 (값: 25/50/75/100)
    hourly: List(HourlyValue),
  )
}

/// 자외선지수. 등급: 0~2(낮음), 3~5(보통), 6~7(높음), 8~10(매우높음), 11+(위험).
/// 06:00 발표: today/tomorrow/dayaftertomorrow. 18:00 발표: tomorrow/dayaftertomorrow/twodaysaftertomorrow.
pub type UvIndex {
  UvIndex(
    code: String,
    area_no: String,
    date: String,
    today: Option(Int),
    tomorrow: Option(Int),
    day_after_tomorrow: Option(Int),
    two_days_after_tomorrow: Option(Int),
  )
}

/// 대기확산지수. 등급: 100(낮음=확산 잘됨), 75(보통), 50(높음), 25(매우높음=확산 안됨).
/// 3시간 간격, 최대 78시간 예측. 연중 서비스.
pub type AirDiffusionIndex {
  AirDiffusionIndex(
    code: String,
    area_no: String,
    date: String,
    /// h3,h6,...h78, 3시간 간격 (값: 25/50/75/100)
    hourly: List(HourlyValue),
  )
}

/// 체감온도(여름철). hourly 값은 체감온도(℃).
/// 서비스 기간: 5/1~9/30. RequestCode로 대상(노인, 어린이, 도로 등) 지정.
pub type SensibleTemperature {
  SensibleTemperature(
    code: String,
    area_no: String,
    date: String,
    /// h1~h78, 1시간 간격 (값: 체감온도 ℃)
    hourly: List(HourlyValue),
  )
}

// ---------------------------------------------------------------------------
// 요청 빌더
// ---------------------------------------------------------------------------

/// 동파가능지수조회 요청을 생성한다.
pub fn freeze_idx(
  service_key key: String,
  area a: area.AreaCode,
  time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getFreezeIdxV2", key, [
    #("areaNo", area.area_code_to_string(a)),
    #("time", time),
  ])
}

/// 자외선지수조회 요청을 생성한다.
pub fn uv_idx(
  service_key key: String,
  area a: area.AreaCode,
  time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getUVIdxV2", key, [
    #("areaNo", area.area_code_to_string(a)),
    #("time", time),
  ])
}

/// 대기확산지수조회 요청을 생성한다.
pub fn air_diffusion_idx(
  service_key key: String,
  area a: area.AreaCode,
  time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getAirDiffusionIdxV2", key, [
    #("areaNo", area.area_code_to_string(a)),
    #("time", time),
  ])
}

/// 체감온도(여름철)조회 요청을 생성한다.
/// request_code로 대상을 지정한다: Elderly(노인), Children(어린이), Rural(농촌),
/// Greenhouse(비닐하우스), Vulnerable(취약거주), Road(도로), Construction(건설), Shipyard(조선소).
pub fn sen_ta_idx(
  service_key key: String,
  area a: area.AreaCode,
  time time: String,
  request_code code: area.RequestCode,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getSenTaIdxV2", key, [
    #("areaNo", area.area_code_to_string(a)),
    #("time", time),
    #("requestCode", area.request_code_to_string(code)),
  ])
}

// ---------------------------------------------------------------------------
// 파이프라인 함수
// ---------------------------------------------------------------------------

/// 한 페이지 결과 수를 설정한다 (기본값: 10).
pub fn with_rows(req: Request(String), rows: Int) -> Request(String) {
  internal.update_query_param(req, "numOfRows", int.to_string(rows))
}

/// 페이지 번호를 설정한다 (기본값: 1).
pub fn with_page(req: Request(String), page: Int) -> Request(String) {
  internal.update_query_param(req, "pageNo", int.to_string(page))
}

// ---------------------------------------------------------------------------
// 편의 함수
// ---------------------------------------------------------------------------

/// HourlyValue 리스트에서 특정 시간의 예측값을 조회한다.
///
/// ```gleam
/// let assert Ok(freeze) = living_index.decode_freeze_idx(response)
/// case living_index.find_hourly(freeze.hourly, 6) {
///   Some(value) -> // 6시간 후 동파가능지수
///   None -> // 해당 시간 데이터 없음
/// }
/// ```
pub fn find_hourly(hourly: List(HourlyValue), hour: Int) -> Option(Int) {
  hourly
  |> list.find(fn(hv) { hv.hour == hour })
  |> option.from_result
  |> option.then(fn(hv) { hv.value })
}

// ---------------------------------------------------------------------------
// 디코더
// ---------------------------------------------------------------------------

/// 동파가능지수 응답을 디코딩한다.
pub fn decode_freeze_idx(
  response: Response(String),
) -> Result(FreezeIndex, ApiError) {
  let decoder = {
    use code <- decode.field("code", decode.string)
    use area_no <- decode.field("areaNo", decode.string)
    use date <- decode.field("date", decode.string)
    decode.success(#(code, area_no, date))
  }
  // 먼저 기본 필드를 디코딩하고, 별도로 hourly 필드를 추출
  case internal.decode_response_single_item(response.body, decoder) {
    Ok(#(code, area_no, date)) -> {
      let hourly = decode_hourly_fields(response.body, hourly_hours())
      Ok(FreezeIndex(code: code, area_no: area_no, date: date, hourly: hourly))
    }
    Error(e) -> Error(e)
  }
}

/// 자외선지수 응답을 디코딩한다.
pub fn decode_uv_idx(response: Response(String)) -> Result(UvIndex, ApiError) {
  let decoder = {
    use code <- decode.field("code", decode.string)
    use area_no <- decode.field("areaNo", decode.string)
    use date <- decode.field("date", decode.string)
    use today <- decode.optional_field(
      "today",
      None,
      decode.optional(decode.int),
    )
    use tomorrow <- decode.optional_field(
      "tomorrow",
      None,
      decode.optional(decode.int),
    )
    use day_after <- decode.optional_field(
      "dayaftertomorrow",
      None,
      decode.optional(decode.int),
    )
    use two_days <- decode.optional_field(
      "twodaysaftertomorrow",
      None,
      decode.optional(decode.int),
    )
    decode.success(UvIndex(
      code: code,
      area_no: area_no,
      date: date,
      today: today,
      tomorrow: tomorrow,
      day_after_tomorrow: day_after,
      two_days_after_tomorrow: two_days,
    ))
  }
  internal.decode_response_single_item(response.body, decoder)
}

/// 대기확산지수 응답을 디코딩한다.
pub fn decode_air_diffusion_idx(
  response: Response(String),
) -> Result(AirDiffusionIndex, ApiError) {
  let decoder = {
    use code <- decode.field("code", decode.string)
    use area_no <- decode.field("areaNo", decode.string)
    use date <- decode.field("date", decode.string)
    decode.success(#(code, area_no, date))
  }
  case internal.decode_response_single_item(response.body, decoder) {
    Ok(#(code, area_no, date)) -> {
      let hourly = decode_hourly_fields(response.body, three_hourly_hours())
      Ok(AirDiffusionIndex(
        code: code,
        area_no: area_no,
        date: date,
        hourly: hourly,
      ))
    }
    Error(e) -> Error(e)
  }
}

/// 체감온도 응답을 디코딩한다.
pub fn decode_sen_ta_idx(
  response: Response(String),
) -> Result(SensibleTemperature, ApiError) {
  let decoder = {
    use code <- decode.field("code", decode.string)
    use area_no <- decode.field("areaNo", decode.string)
    use date <- decode.field("date", decode.string)
    decode.success(#(code, area_no, date))
  }
  case internal.decode_response_single_item(response.body, decoder) {
    Ok(#(code, area_no, date)) -> {
      let hourly = decode_hourly_fields(response.body, hourly_hours())
      Ok(SensibleTemperature(
        code: code,
        area_no: area_no,
        date: date,
        hourly: hourly,
      ))
    }
    Error(e) -> Error(e)
  }
}

// ---------------------------------------------------------------------------
// Hourly 필드 디코딩 헬퍼
// ---------------------------------------------------------------------------

/// h1~h78 (1시간 간격)
fn hourly_hours() -> List(Int) {
  make_range(1, 78, [])
}

/// h3,h6,...h78 (3시간 간격)
fn three_hourly_hours() -> List(Int) {
  make_range(1, 26, [])
  |> list.map(fn(i) { i * 3 })
}

fn make_range(from: Int, to: Int, acc: List(Int)) -> List(Int) {
  case from > to {
    True -> list.reverse(acc)
    False -> make_range(from + 1, to, [from, ..acc])
  }
}

/// 응답 JSON에서 hN 필드를 추출하여 HourlyValue 리스트로 변환한다.
/// 전체 응답의 첫 번째 아이템에서 hN 필드들을 추출한다.
fn decode_hourly_fields(body: String, hours: List(Int)) -> List(HourlyValue) {
  hours
  |> list.map(fn(h) {
    let field_name = "h" <> int.to_string(h)
    // item 배열에서 첫 번째 아이템의 필드를 가져온다
    let items_decoder =
      decode.at(
        ["response", "body", "items", "item"],
        decode.list({
          use val <- decode.optional_field(
            field_name,
            None,
            decode.optional(decode.int),
          )
          decode.success(val)
        }),
      )
    let value = case json.parse(body, items_decoder) {
      Ok([first, ..]) -> first
      _ -> None
    }
    HourlyValue(hour: h, value: value)
  })
}
