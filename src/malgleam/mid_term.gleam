//// 중기예보 조회서비스 (MidFcstInfoService).
//// 중기전망, 중기육상예보, 중기기온, 중기해상예보 4개 엔드포인트를 제공한다.

import gleam/dynamic/decode
import gleam/http/request.{type Request}
import gleam/http/response.{type Response}
import gleam/int
import gleam/option.{type Option, None, Some}
import malgleam/error.{type ApiError}
import malgleam/internal
import malgleam/region
import malgleam/weather.{type MidWeather}

const base_host = "apis.data.go.kr"

const base_path = "/1360000/MidFcstInfoService"

// ---------------------------------------------------------------------------
// 응답 타입
// ---------------------------------------------------------------------------

/// 중기전망 (텍스트 예보).
pub type MidOutlook {
  MidOutlook(forecast_text: String)
}

/// 중기육상예보 일별 데이터.
/// days 4~7은 AM/PM(rain_am/pm, weather_am/pm) 사용,
/// days 8~10은 하루 단위(rain, weather) 사용.
/// 18:00 발표 시 day 4 데이터는 기본값(0/빈문자열)이 될 수 있다.
pub type LandDayForecast {
  LandDayForecast(
    day: Int,
    /// 오전 강수확률 (%, days 4~7)
    rain_am: Option(Int),
    /// 오후 강수확률 (%, days 4~7)
    rain_pm: Option(Int),
    /// 하루 강수확률 (%, days 8~10)
    rain: Option(Int),
    /// 오전 날씨 (days 4~7)
    weather_am: Option(MidWeather),
    /// 오후 날씨 (days 4~7)
    weather_pm: Option(MidWeather),
    /// 하루 날씨 (days 8~10)
    weather: Option(MidWeather),
  )
}

/// 중기육상예보.
pub type MidLandForecast {
  MidLandForecast(reg_id: String, days: List(LandDayForecast))
}

/// 중기기온예보 일별 데이터.
/// 최저/최고기온과 각각의 예측 범위(low~high)를 포함한다 (단위: ℃).
pub type TempDayForecast {
  TempDayForecast(
    day: Int,
    /// 최저기온 (℃)
    min_temp: Int,
    /// 최저기온 하한 (℃)
    min_temp_low: Int,
    /// 최저기온 상한 (℃)
    min_temp_high: Int,
    /// 최고기온 (℃)
    max_temp: Int,
    /// 최고기온 하한 (℃)
    max_temp_low: Int,
    /// 최고기온 상한 (℃)
    max_temp_high: Int,
  )
}

/// 중기기온예보.
pub type MidTempForecast {
  MidTempForecast(reg_id: String, days: List(TempDayForecast))
}

/// 중기해상예보 일별 데이터.
/// days 4~7은 AM/PM, days 8~10은 하루 단위. 파고 단위: m.
pub type SeaDayForecast {
  SeaDayForecast(
    day: Int,
    weather_am: Option(MidWeather),
    weather_pm: Option(MidWeather),
    weather: Option(MidWeather),
    wave_min_am: Option(Float),
    wave_max_am: Option(Float),
    wave_min_pm: Option(Float),
    wave_max_pm: Option(Float),
    wave_min: Option(Float),
    wave_max: Option(Float),
  )
}

/// 중기해상예보.
pub type MidSeaForecast {
  MidSeaForecast(reg_id: String, days: List(SeaDayForecast))
}

// ---------------------------------------------------------------------------
// 요청 빌더
// ---------------------------------------------------------------------------

/// 중기전망조회 요청을 생성한다.
/// forecast_time 형식: "YYYYMMDDhhmm" (예: "202401010600"). 06:00 또는 18:00만 유효.
pub fn mid_fcst(
  service_key key: String,
  station station: region.StationId,
  forecast_time tm_fc: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getMidFcst", key, [
    #("stnId", region.station_id_to_string(station)),
    #("tmFc", tm_fc),
  ])
}

/// 중기육상예보조회 요청을 생성한다.
/// forecast_time 형식: "YYYYMMDDhhmm". 06:00 발표는 4일차 포함, 18:00은 5일차부터.
pub fn mid_land_fcst(
  service_key key: String,
  region reg: region.LandRegionId,
  forecast_time tm_fc: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getMidLandFcst", key, [
    #("regId", region.land_region_id_to_string(reg)),
    #("tmFc", tm_fc),
  ])
}

/// 중기기온조회 요청을 생성한다.
pub fn mid_ta(
  service_key key: String,
  region reg: region.TempRegionId,
  forecast_time tm_fc: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getMidTa", key, [
    #("regId", region.temp_region_id_to_string(reg)),
    #("tmFc", tm_fc),
  ])
}

/// 중기해상예보조회 요청을 생성한다.
pub fn mid_sea_fcst(
  service_key key: String,
  region reg: region.SeaRegionId,
  forecast_time tm_fc: String,
) -> Request(String) {
  internal.base_request(base_host, base_path <> "/getMidSeaFcst", key, [
    #("regId", region.sea_region_id_to_string(reg)),
    #("tmFc", tm_fc),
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
// 디코더
// ---------------------------------------------------------------------------

/// 중기전망 응답을 디코딩한다.
pub fn decode_mid_fcst(
  response: Response(String),
) -> Result(MidOutlook, ApiError) {
  let decoder = {
    use wf_sv <- decode.field("wfSv", decode.string)
    decode.success(MidOutlook(forecast_text: wf_sv))
  }
  internal.decode_response_single_item(response.body, decoder)
}

/// 중기육상예보 응답을 디코딩한다.
pub fn decode_mid_land_fcst(
  response: Response(String),
) -> Result(MidLandForecast, ApiError) {
  let decoder = {
    use reg_id <- decode.field("regId", decode.string)
    // Days 4~7: AM/PM
    use rn_st4_am <- decode.optional_field("rnSt4Am", 0, decode.int)
    use rn_st4_pm <- decode.optional_field("rnSt4Pm", 0, decode.int)
    use wf4_am <- decode.optional_field("wf4Am", "", decode.string)
    use wf4_pm <- decode.optional_field("wf4Pm", "", decode.string)
    use rn_st5_am <- decode.optional_field("rnSt5Am", 0, decode.int)
    use rn_st5_pm <- decode.optional_field("rnSt5Pm", 0, decode.int)
    use wf5_am <- decode.optional_field("wf5Am", "", decode.string)
    use wf5_pm <- decode.optional_field("wf5Pm", "", decode.string)
    use rn_st6_am <- decode.optional_field("rnSt6Am", 0, decode.int)
    use rn_st6_pm <- decode.optional_field("rnSt6Pm", 0, decode.int)
    use wf6_am <- decode.optional_field("wf6Am", "", decode.string)
    use wf6_pm <- decode.optional_field("wf6Pm", "", decode.string)
    use rn_st7_am <- decode.optional_field("rnSt7Am", 0, decode.int)
    use rn_st7_pm <- decode.optional_field("rnSt7Pm", 0, decode.int)
    use wf7_am <- decode.optional_field("wf7Am", "", decode.string)
    use wf7_pm <- decode.optional_field("wf7Pm", "", decode.string)
    // Days 8~10: 하루 단위
    use rn_st8 <- decode.optional_field("rnSt8", 0, decode.int)
    use wf8 <- decode.optional_field("wf8", "", decode.string)
    use rn_st9 <- decode.optional_field("rnSt9", 0, decode.int)
    use wf9 <- decode.optional_field("wf9", "", decode.string)
    use rn_st10 <- decode.optional_field("rnSt10", 0, decode.int)
    use wf10 <- decode.optional_field("wf10", "", decode.string)

    let days = [
      make_land_day_ampm(4, rn_st4_am, rn_st4_pm, wf4_am, wf4_pm),
      make_land_day_ampm(5, rn_st5_am, rn_st5_pm, wf5_am, wf5_pm),
      make_land_day_ampm(6, rn_st6_am, rn_st6_pm, wf6_am, wf6_pm),
      make_land_day_ampm(7, rn_st7_am, rn_st7_pm, wf7_am, wf7_pm),
      make_land_day_daily(8, rn_st8, wf8),
      make_land_day_daily(9, rn_st9, wf9),
      make_land_day_daily(10, rn_st10, wf10),
    ]
    decode.success(MidLandForecast(reg_id: reg_id, days: days))
  }
  internal.decode_response_single_item(response.body, decoder)
}

/// 중기기온 응답을 디코딩한다.
pub fn decode_mid_ta(
  response: Response(String),
) -> Result(MidTempForecast, ApiError) {
  let decoder = {
    use reg_id <- decode.field("regId", decode.string)
    use ta_min4 <- decode.optional_field("taMin4", 0, decode.int)
    use ta_min4_low <- decode.optional_field("taMin4Low", 0, decode.int)
    use ta_min4_high <- decode.optional_field("taMin4High", 0, decode.int)
    use ta_max4 <- decode.optional_field("taMax4", 0, decode.int)
    use ta_max4_low <- decode.optional_field("taMax4Low", 0, decode.int)
    use ta_max4_high <- decode.optional_field("taMax4High", 0, decode.int)
    use ta_min5 <- decode.field("taMin5", decode.int)
    use ta_min5_low <- decode.field("taMin5Low", decode.int)
    use ta_min5_high <- decode.field("taMin5High", decode.int)
    use ta_max5 <- decode.field("taMax5", decode.int)
    use ta_max5_low <- decode.field("taMax5Low", decode.int)
    use ta_max5_high <- decode.field("taMax5High", decode.int)
    use ta_min6 <- decode.field("taMin6", decode.int)
    use ta_min6_low <- decode.field("taMin6Low", decode.int)
    use ta_min6_high <- decode.field("taMin6High", decode.int)
    use ta_max6 <- decode.field("taMax6", decode.int)
    use ta_max6_low <- decode.field("taMax6Low", decode.int)
    use ta_max6_high <- decode.field("taMax6High", decode.int)
    use ta_min7 <- decode.field("taMin7", decode.int)
    use ta_min7_low <- decode.field("taMin7Low", decode.int)
    use ta_min7_high <- decode.field("taMin7High", decode.int)
    use ta_max7 <- decode.field("taMax7", decode.int)
    use ta_max7_low <- decode.field("taMax7Low", decode.int)
    use ta_max7_high <- decode.field("taMax7High", decode.int)
    use ta_min8 <- decode.field("taMin8", decode.int)
    use ta_min8_low <- decode.field("taMin8Low", decode.int)
    use ta_min8_high <- decode.field("taMin8High", decode.int)
    use ta_max8 <- decode.field("taMax8", decode.int)
    use ta_max8_low <- decode.field("taMax8Low", decode.int)
    use ta_max8_high <- decode.field("taMax8High", decode.int)
    use ta_min9 <- decode.field("taMin9", decode.int)
    use ta_min9_low <- decode.field("taMin9Low", decode.int)
    use ta_min9_high <- decode.field("taMin9High", decode.int)
    use ta_max9 <- decode.field("taMax9", decode.int)
    use ta_max9_low <- decode.field("taMax9Low", decode.int)
    use ta_max9_high <- decode.field("taMax9High", decode.int)
    use ta_min10 <- decode.field("taMin10", decode.int)
    use ta_min10_low <- decode.field("taMin10Low", decode.int)
    use ta_min10_high <- decode.field("taMin10High", decode.int)
    use ta_max10 <- decode.field("taMax10", decode.int)
    use ta_max10_low <- decode.field("taMax10Low", decode.int)
    use ta_max10_high <- decode.field("taMax10High", decode.int)

    let days = [
      TempDayForecast(
        4,
        ta_min4,
        ta_min4_low,
        ta_min4_high,
        ta_max4,
        ta_max4_low,
        ta_max4_high,
      ),
      TempDayForecast(
        5,
        ta_min5,
        ta_min5_low,
        ta_min5_high,
        ta_max5,
        ta_max5_low,
        ta_max5_high,
      ),
      TempDayForecast(
        6,
        ta_min6,
        ta_min6_low,
        ta_min6_high,
        ta_max6,
        ta_max6_low,
        ta_max6_high,
      ),
      TempDayForecast(
        7,
        ta_min7,
        ta_min7_low,
        ta_min7_high,
        ta_max7,
        ta_max7_low,
        ta_max7_high,
      ),
      TempDayForecast(
        8,
        ta_min8,
        ta_min8_low,
        ta_min8_high,
        ta_max8,
        ta_max8_low,
        ta_max8_high,
      ),
      TempDayForecast(
        9,
        ta_min9,
        ta_min9_low,
        ta_min9_high,
        ta_max9,
        ta_max9_low,
        ta_max9_high,
      ),
      TempDayForecast(
        10,
        ta_min10,
        ta_min10_low,
        ta_min10_high,
        ta_max10,
        ta_max10_low,
        ta_max10_high,
      ),
    ]
    decode.success(MidTempForecast(reg_id: reg_id, days: days))
  }
  internal.decode_response_single_item(response.body, decoder)
}

/// 중기해상예보 응답을 디코딩한다.
pub fn decode_mid_sea_fcst(
  response: Response(String),
) -> Result(MidSeaForecast, ApiError) {
  let decoder = {
    use reg_id <- decode.field("regId", decode.string)
    // Days 4~7: AM/PM weather + wave
    use wf4_am <- decode.optional_field("wf4Am", "", decode.string)
    use wf4_pm <- decode.optional_field("wf4Pm", "", decode.string)
    use wh4_a_am <- decode.optional_field("wh4AAm", 0.0, decode.float)
    use wh4_a_pm <- decode.optional_field("wh4APm", 0.0, decode.float)
    use wh4_b_am <- decode.optional_field("wh4BAm", 0.0, decode.float)
    use wh4_b_pm <- decode.optional_field("wh4BPm", 0.0, decode.float)
    use wf5_am <- decode.optional_field("wf5Am", "", decode.string)
    use wf5_pm <- decode.optional_field("wf5Pm", "", decode.string)
    use wh5_a_am <- decode.optional_field("wh5AAm", 0.0, decode.float)
    use wh5_a_pm <- decode.optional_field("wh5APm", 0.0, decode.float)
    use wh5_b_am <- decode.optional_field("wh5BAm", 0.0, decode.float)
    use wh5_b_pm <- decode.optional_field("wh5BPm", 0.0, decode.float)
    use wf6_am <- decode.optional_field("wf6Am", "", decode.string)
    use wf6_pm <- decode.optional_field("wf6Pm", "", decode.string)
    use wh6_a_am <- decode.optional_field("wh6AAm", 0.0, decode.float)
    use wh6_a_pm <- decode.optional_field("wh6APm", 0.0, decode.float)
    use wh6_b_am <- decode.optional_field("wh6BAm", 0.0, decode.float)
    use wh6_b_pm <- decode.optional_field("wh6BPm", 0.0, decode.float)
    use wf7_am <- decode.optional_field("wf7Am", "", decode.string)
    use wf7_pm <- decode.optional_field("wf7Pm", "", decode.string)
    use wh7_a_am <- decode.optional_field("wh7AAm", 0.0, decode.float)
    use wh7_a_pm <- decode.optional_field("wh7APm", 0.0, decode.float)
    use wh7_b_am <- decode.optional_field("wh7BAm", 0.0, decode.float)
    use wh7_b_pm <- decode.optional_field("wh7BPm", 0.0, decode.float)
    // Days 8~10: daily
    use wf8 <- decode.optional_field("wf8", "", decode.string)
    use wh8_a <- decode.optional_field("wh8A", 0.0, decode.float)
    use wh8_b <- decode.optional_field("wh8B", 0.0, decode.float)
    use wf9 <- decode.optional_field("wf9", "", decode.string)
    use wh9_a <- decode.optional_field("wh9A", 0.0, decode.float)
    use wh9_b <- decode.optional_field("wh9B", 0.0, decode.float)
    use wf10 <- decode.optional_field("wf10", "", decode.string)
    use wh10_a <- decode.optional_field("wh10A", 0.0, decode.float)
    use wh10_b <- decode.optional_field("wh10B", 0.0, decode.float)

    let days = [
      make_sea_day_ampm(
        4,
        wf4_am,
        wf4_pm,
        wh4_a_am,
        wh4_b_am,
        wh4_a_pm,
        wh4_b_pm,
      ),
      make_sea_day_ampm(
        5,
        wf5_am,
        wf5_pm,
        wh5_a_am,
        wh5_b_am,
        wh5_a_pm,
        wh5_b_pm,
      ),
      make_sea_day_ampm(
        6,
        wf6_am,
        wf6_pm,
        wh6_a_am,
        wh6_b_am,
        wh6_a_pm,
        wh6_b_pm,
      ),
      make_sea_day_ampm(
        7,
        wf7_am,
        wf7_pm,
        wh7_a_am,
        wh7_b_am,
        wh7_a_pm,
        wh7_b_pm,
      ),
      make_sea_day_daily(8, wf8, wh8_a, wh8_b),
      make_sea_day_daily(9, wf9, wh9_a, wh9_b),
      make_sea_day_daily(10, wf10, wh10_a, wh10_b),
    ]
    decode.success(MidSeaForecast(reg_id: reg_id, days: days))
  }
  internal.decode_response_single_item(response.body, decoder)
}

// ---------------------------------------------------------------------------
// 헬퍼 함수
// ---------------------------------------------------------------------------

fn make_land_day_ampm(
  day: Int,
  rain_am: Int,
  rain_pm: Int,
  wf_am: String,
  wf_pm: String,
) -> LandDayForecast {
  LandDayForecast(
    day: day,
    rain_am: Some(rain_am),
    rain_pm: Some(rain_pm),
    rain: None,
    weather_am: parse_mid_weather_opt(wf_am),
    weather_pm: parse_mid_weather_opt(wf_pm),
    weather: None,
  )
}

fn make_land_day_daily(day: Int, rain: Int, wf: String) -> LandDayForecast {
  LandDayForecast(
    day: day,
    rain_am: None,
    rain_pm: None,
    rain: Some(rain),
    weather_am: None,
    weather_pm: None,
    weather: parse_mid_weather_opt(wf),
  )
}

fn make_sea_day_ampm(
  day: Int,
  wf_am: String,
  wf_pm: String,
  wh_a_am: Float,
  wh_b_am: Float,
  wh_a_pm: Float,
  wh_b_pm: Float,
) -> SeaDayForecast {
  SeaDayForecast(
    day: day,
    weather_am: parse_mid_weather_opt(wf_am),
    weather_pm: parse_mid_weather_opt(wf_pm),
    weather: None,
    wave_min_am: Some(wh_a_am),
    wave_max_am: Some(wh_b_am),
    wave_min_pm: Some(wh_a_pm),
    wave_max_pm: Some(wh_b_pm),
    wave_min: None,
    wave_max: None,
  )
}

fn make_sea_day_daily(
  day: Int,
  wf: String,
  wh_a: Float,
  wh_b: Float,
) -> SeaDayForecast {
  SeaDayForecast(
    day: day,
    weather_am: None,
    weather_pm: None,
    weather: parse_mid_weather_opt(wf),
    wave_min_am: None,
    wave_max_am: None,
    wave_min_pm: None,
    wave_max_pm: None,
    wave_min: Some(wh_a),
    wave_max: Some(wh_b),
  )
}

fn parse_mid_weather_opt(text: String) -> Option(MidWeather) {
  case text {
    "" -> None
    _ ->
      case weather.parse_mid_weather(text) {
        Ok(w) -> Some(w)
        Error(_) -> None
      }
  }
}
