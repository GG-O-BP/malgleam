//// 단기예보 조회서비스 (VilageFcstInfoService_2.0).
//// 초단기실황, 초단기예보, 단기예보, 예보버전 4개 엔드포인트를 제공한다.

import gleam/dict
import gleam/dynamic/decode
import gleam/float
import gleam/http/request.{type Request}
import gleam/http/response.{type Response}
import gleam/int
import gleam/list
import gleam/order
import gleam/string
import malgleam/error.{type ApiError, UnexpectedResponse}
import malgleam/internal
import malgleam/location.{type Location}
import malgleam/weather.{
  type ForecastType, type PrecipitationType, type WindDirection,
}

const base_host = "apis.data.go.kr"

const base_path = "/1360000/VilageFcstInfoService_2.0"

// ---------------------------------------------------------------------------
// 응답 타입
// ---------------------------------------------------------------------------

/// 초단기실황 관측 데이터.
/// 8개 카테고리(T1H, RN1, UUU, VVV, REH, PTY, VEC, WSD)를 하나의 레코드로 집약.
pub type Observation {
  Observation(
    base_date: String,
    base_time: String,
    nx: Int,
    ny: Int,
    /// 기온 (℃)
    temperature: Float,
    /// 1시간 강수량 (mm)
    rainfall: Float,
    /// 습도 (%)
    humidity: Int,
    /// 강수형태
    precipitation_type: PrecipitationType,
    /// 동서바람성분 (m/s, 동쪽 양수)
    wind_u: Float,
    /// 남북바람성분 (m/s, 북쪽 양수)
    wind_v: Float,
    /// 풍향 (16방위)
    wind_direction: WindDirection,
    /// 풍향 원본값 (도)
    wind_direction_degrees: Float,
    /// 풍속 (m/s)
    wind_speed: Float,
  )
}

/// 초단기예보 / 단기예보 개별 아이템.
///
/// category 코드 목록:
/// - 초단기: T1H(기온), RN1(강수량), SKY(하늘), UUU, VVV, REH(습도), PTY(강수형태), LGT(낙뢰), VEC(풍향), WSD(풍속)
/// - 단기: POP(강수확률), PTY, PCP(1시간강수), REH, SNO(신적설), SKY, TMP(기온), TMN(최저), TMX(최고), UUU, VVV, WAV(파고), VEC, WSD
///
/// `parse_sky`, `parse_precipitation_type`, `parse_float_value`, `parse_wind_direction` 헬퍼로 값을 해석할 수 있다.
pub type ForecastItem {
  ForecastItem(
    base_date: String,
    base_time: String,
    fcst_date: String,
    fcst_time: String,
    /// 카테고리 코드 (TMP, POP, SKY, PTY 등)
    category: String,
    /// 예보값 (문자열). 해석 헬퍼 함수 사용 권장.
    fcst_value: String,
    nx: Int,
    ny: Int,
  )
}

/// 예보버전 정보.
pub type ForecastVersion {
  ForecastVersion(file_type: ForecastType, version: String)
}

// ---------------------------------------------------------------------------
// 요청 빌더
// ---------------------------------------------------------------------------

/// 초단기실황조회 요청을 생성한다.
pub fn ultra_srt_ncst(
  service_key key: String,
  location loc: Location,
  base_date date: String,
  base_time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getUltraSrtNcst", key, [
    #("base_date", date),
    #("base_time", time),
    #("nx", int.to_string(location.nx(loc))),
    #("ny", int.to_string(location.ny(loc))),
  ])
}

/// 초단기예보조회 요청을 생성한다.
pub fn ultra_srt_fcst(
  service_key key: String,
  location loc: Location,
  base_date date: String,
  base_time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getUltraSrtFcst", key, [
    #("base_date", date),
    #("base_time", time),
    #("nx", int.to_string(location.nx(loc))),
    #("ny", int.to_string(location.ny(loc))),
  ])
}

/// 단기예보조회 요청을 생성한다.
pub fn vilage_fcst(
  service_key key: String,
  location loc: Location,
  base_date date: String,
  base_time time: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getVilageFcst", key, [
    #("base_date", date),
    #("base_time", time),
    #("nx", int.to_string(location.nx(loc))),
    #("ny", int.to_string(location.ny(loc))),
  ])
}

/// 예보버전조회 요청을 생성한다.
pub fn fcst_version(
  service_key key: String,
  forecast_type ftype: ForecastType,
  base_datetime datetime: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getFcstVersion", key, [
    #("ftype", weather.forecast_type_to_string(ftype)),
    #("basedatetime", datetime),
  ])
}

// ---------------------------------------------------------------------------
// 파이프라인 함수
// ---------------------------------------------------------------------------

/// 한 페이지 결과 수를 설정한다 (기본값: 10).
///
/// ```gleam
/// short_term.vilage_fcst(key, location.seoul, "20240101", "0500")
/// |> short_term.with_rows(100)
/// ```
pub fn with_rows(req: Request(String), rows: Int) -> Request(String) {
  internal.update_query_param(req, "numOfRows", int.to_string(rows))
}

/// 페이지 번호를 설정한다 (기본값: 1).
pub fn with_page(req: Request(String), page: Int) -> Request(String) {
  internal.update_query_param(req, "pageNo", int.to_string(page))
}

// ---------------------------------------------------------------------------
// 디코더
// ---------------------------------------------------------------------------

/// 초단기실황 응답을 디코딩한다.
/// 8개 카테고리 아이템을 하나의 Observation 레코드로 합산한다.
pub fn decode_ultra_srt_ncst(
  response: Response(String),
) -> Result(Observation, ApiError) {
  let raw_decoder = {
    use category <- decode.field("category", decode.string)
    use obsr_value <- decode.field("obsrValue", decode.string)
    use base_date <- decode.field("baseDate", decode.string)
    use base_time <- decode.field("baseTime", decode.string)
    use nx <- decode.field("nx", decode.int)
    use ny <- decode.field("ny", decode.int)
    decode.success(#(category, obsr_value, base_date, base_time, nx, ny))
  }

  case internal.decode_response_items(response.body, raw_decoder) {
    Ok(items) -> items_to_observation(items)
    Error(e) -> Error(e)
  }
}

fn items_to_observation(
  items: List(#(String, String, String, String, Int, Int)),
) -> Result(Observation, ApiError) {
  case items {
    [#(_, _, bd, bt, nx, ny), ..] -> {
      let base =
        Observation(
          base_date: bd,
          base_time: bt,
          nx: nx,
          ny: ny,
          temperature: 0.0,
          rainfall: 0.0,
          humidity: 0,
          precipitation_type: weather.NoPrecipitation,
          wind_u: 0.0,
          wind_v: 0.0,
          wind_direction: weather.N,
          wind_direction_degrees: 0.0,
          wind_speed: 0.0,
        )
      Ok(
        list.fold(items, base, fn(obs, item) {
          let #(cat, val, _, _, _, _) = item
          let fval = parse_float_or_zero(val)
          let ival = parse_int_or_zero(val)
          case cat {
            "T1H" -> Observation(..obs, temperature: fval)
            "RN1" -> Observation(..obs, rainfall: fval)
            "REH" -> Observation(..obs, humidity: ival)
            "PTY" ->
              Observation(
                ..obs,
                precipitation_type: case weather.parse_precipitation_type(val) {
                  Ok(pt) -> pt
                  Error(_) -> weather.NoPrecipitation
                },
              )
            "UUU" -> Observation(..obs, wind_u: fval)
            "VVV" -> Observation(..obs, wind_v: fval)
            "VEC" ->
              Observation(
                ..obs,
                wind_direction_degrees: fval,
                wind_direction: weather.wind_direction_from_degrees(fval),
              )
            "WSD" -> Observation(..obs, wind_speed: fval)
            _ -> obs
          }
        }),
      )
    }
    [] -> Error(UnexpectedResponse(body: "No items to build observation"))
  }
}

/// 초단기예보 응답을 디코딩한다.
pub fn decode_ultra_srt_fcst(
  response: Response(String),
) -> Result(List(ForecastItem), ApiError) {
  internal.decode_response_items(response.body, forecast_item_decoder())
}

/// 단기예보 응답을 디코딩한다.
pub fn decode_vilage_fcst(
  response: Response(String),
) -> Result(List(ForecastItem), ApiError) {
  internal.decode_response_items(response.body, forecast_item_decoder())
}

/// 예보버전 응답을 디코딩한다.
pub fn decode_fcst_version(
  response: Response(String),
) -> Result(List(ForecastVersion), ApiError) {
  let version_decoder = {
    use filetype <- decode.field("filetype", decode.string)
    use version <- decode.field("version", decode.string)
    let ft = case weather.parse_forecast_type(filetype) {
      Ok(t) -> t
      Error(_) -> weather.ShortForecast
    }
    decode.success(ForecastVersion(file_type: ft, version: version))
  }
  internal.decode_response_items(response.body, version_decoder)
}

fn forecast_item_decoder() -> decode.Decoder(ForecastItem) {
  use base_date <- decode.field("baseDate", decode.string)
  use base_time <- decode.field("baseTime", decode.string)
  use fcst_date <- decode.field("fcstDate", decode.string)
  use fcst_time <- decode.field("fcstTime", decode.string)
  use category <- decode.field("category", decode.string)
  use fcst_value <- decode.field("fcstValue", decode.string)
  use nx <- decode.field("nx", decode.int)
  use ny <- decode.field("ny", decode.int)
  decode.success(ForecastItem(
    base_date: base_date,
    base_time: base_time,
    fcst_date: fcst_date,
    fcst_time: fcst_time,
    category: category,
    fcst_value: fcst_value,
    nx: nx,
    ny: ny,
  ))
}

// ---------------------------------------------------------------------------
// ForecastItem 해석 편의 함수
// ---------------------------------------------------------------------------

/// ForecastItem에서 하늘상태를 파싱한다.
/// category가 "SKY"일 때 사용한다.
///
/// ```gleam
/// case short_term.parse_sky(item) {
///   Ok(Clear) -> "맑음"
///   Ok(MostlyCloudy) -> "구름많음"
///   Ok(Overcast) -> "흐림"
///   Error(Nil) -> "해당 없음"
/// }
/// ```
pub fn parse_sky(item: ForecastItem) -> Result(weather.Sky, Nil) {
  case item.category {
    "SKY" -> weather.parse_sky(item.fcst_value)
    _ -> Error(Nil)
  }
}

/// ForecastItem에서 강수형태를 파싱한다.
/// category가 "PTY"일 때 사용한다.
pub fn parse_precipitation_type(
  item: ForecastItem,
) -> Result(weather.PrecipitationType, Nil) {
  case item.category {
    "PTY" -> weather.parse_precipitation_type(item.fcst_value)
    _ -> Error(Nil)
  }
}

/// ForecastItem에서 기온/수치값을 Float로 파싱한다.
/// TMP, T1H, TMN, TMX, UUU, VVV, WSD, WAV, POP, REH 등에 사용 가능.
pub fn parse_float_value(item: ForecastItem) -> Result(Float, Nil) {
  case float.parse(item.fcst_value) {
    Ok(f) -> Ok(f)
    Error(_) ->
      case int.parse(item.fcst_value) {
        Ok(i) -> Ok(int.to_float(i))
        Error(_) -> Error(Nil)
      }
  }
}

/// ForecastItem에서 풍향(16방위)을 파싱한다.
/// category가 "VEC"일 때 사용한다.
pub fn parse_wind_direction(
  item: ForecastItem,
) -> Result(weather.WindDirection, Nil) {
  case item.category {
    "VEC" ->
      case parse_float_value(item) {
        Ok(deg) -> Ok(weather.wind_direction_from_degrees(deg))
        Error(_) -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

/// ForecastItem 리스트를 예보시각(fcst_date, fcst_time) 기준으로 그룹핑한다.
/// 같은 시각의 여러 카테고리 아이템이 하나의 그룹으로 묶인다.
///
/// 반환: `List(#(fcst_date, fcst_time, List(ForecastItem)))`
pub fn group_by_time(
  items: List(ForecastItem),
) -> List(#(String, String, List(ForecastItem))) {
  items
  |> list.group(fn(item) { #(item.fcst_date, item.fcst_time) })
  |> dict.to_list
  |> list.map(fn(entry) {
    let #(#(date, time), group) = entry
    #(date, time, group)
  })
  |> list.sort(fn(a, b) {
    let #(ad, at, _) = a
    let #(bd, bt, _) = b
    case string.compare(ad, bd) {
      order.Eq -> string.compare(at, bt)
      other -> other
    }
  })
}

// ---------------------------------------------------------------------------
// 유틸리티
// ---------------------------------------------------------------------------

fn parse_float_or_zero(s: String) -> Float {
  case float.parse(s) {
    Ok(f) -> f
    Error(_) ->
      case int.parse(s) {
        Ok(i) -> int.to_float(i)
        Error(_) -> 0.0
      }
  }
}

fn parse_int_or_zero(s: String) -> Int {
  case int.parse(s) {
    Ok(i) -> i
    Error(_) -> 0
  }
}
