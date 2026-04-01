//// 단기예보·중기예보 공용 기상 응답 타입.
//// 하늘상태, 강수형태, 풍향 등을 패턴 매칭 가능한 variant로 제공한다.

import gleam/float
import gleam/int

// ---------------------------------------------------------------------------
// 하늘상태 (SKY)
// ---------------------------------------------------------------------------

/// 하늘상태 코드 (1: 맑음, 3: 구름많음, 4: 흐림).
pub type Sky {
  Clear
  MostlyCloudy
  Overcast
}

/// 하늘상태 코드 문자열("1","3","4")을 파싱한다.
pub fn parse_sky(value: String) -> Result(Sky, Nil) {
  case value {
    "1" -> Ok(Clear)
    "3" -> Ok(MostlyCloudy)
    "4" -> Ok(Overcast)
    _ -> Error(Nil)
  }
}

// ---------------------------------------------------------------------------
// 강수형태 (PTY)
// ---------------------------------------------------------------------------

/// 강수형태 코드.
/// 단기: 0(없음), 1(비), 2(비/눈), 3(눈), 4(소나기)
/// 초단기: 0~3 + 5(빗방울), 6(빗방울눈날림), 7(눈날림)
pub type PrecipitationType {
  NoPrecipitation
  Rain
  RainAndSnow
  Snow
  Shower
  Drizzle
  DrizzleAndSnowDrift
  SnowDrift
}

/// 강수형태 코드 문자열("0"~"7")을 파싱한다.
pub fn parse_precipitation_type(value: String) -> Result(PrecipitationType, Nil) {
  case value {
    "0" -> Ok(NoPrecipitation)
    "1" -> Ok(Rain)
    "2" -> Ok(RainAndSnow)
    "3" -> Ok(Snow)
    "4" -> Ok(Shower)
    "5" -> Ok(Drizzle)
    "6" -> Ok(DrizzleAndSnowDrift)
    "7" -> Ok(SnowDrift)
    _ -> Error(Nil)
  }
}

// ---------------------------------------------------------------------------
// 풍향 (VEC) — 16방위
// ---------------------------------------------------------------------------

/// 16방위 풍향.
pub type WindDirection {
  N
  NNE
  NE
  ENE
  E
  ESE
  SE
  SSE
  S
  SSW
  SW
  WSW
  W
  WNW
  NW
  NNW
}

/// 풍향 각도(도)를 16방위로 변환한다.
/// 공식: floor((degrees + 22.5 * 0.5) / 22.5) → 0~16 인덱스
pub fn wind_direction_from_degrees(degrees: Float) -> WindDirection {
  let index = float.truncate({ degrees +. 11.25 } /. 22.5)
  case int.remainder(index, 16) {
    Ok(0) -> N
    Ok(1) -> NNE
    Ok(2) -> NE
    Ok(3) -> ENE
    Ok(4) -> E
    Ok(5) -> ESE
    Ok(6) -> SE
    Ok(7) -> SSE
    Ok(8) -> S
    Ok(9) -> SSW
    Ok(10) -> SW
    Ok(11) -> WSW
    Ok(12) -> W
    Ok(13) -> WNW
    Ok(14) -> NW
    Ok(15) -> NNW
    _ -> N
  }
}

// ---------------------------------------------------------------------------
// 예보 파일 타입 (getFcstVersion용)
// ---------------------------------------------------------------------------

/// 예보 파일 타입.
pub type ForecastType {
  /// ODAM — 초단기실황
  UltraShortObservation
  /// VSRT — 초단기예보
  UltraShortForecast
  /// SHRT — 단기예보
  ShortForecast
}

/// 예보 타입 문자열("ODAM","VSRT","SHRT")을 파싱한다.
pub fn parse_forecast_type(value: String) -> Result(ForecastType, Nil) {
  case value {
    "ODAM" -> Ok(UltraShortObservation)
    "VSRT" -> Ok(UltraShortForecast)
    "SHRT" -> Ok(ShortForecast)
    _ -> Error(Nil)
  }
}

/// ForecastType을 API 요청용 문자열로 변환한다.
pub fn forecast_type_to_string(ft: ForecastType) -> String {
  case ft {
    UltraShortObservation -> "ODAM"
    UltraShortForecast -> "VSRT"
    ShortForecast -> "SHRT"
  }
}

// ---------------------------------------------------------------------------
// 중기예보 날씨 상태 (wf 필드)
// ---------------------------------------------------------------------------

/// 중기예보의 날씨 상태 (11개 variant).
pub type MidWeather {
  /// 맑음
  MidClear
  /// 구름많음
  MidMostlyCloudy
  /// 구름많고 비
  MidMostlyCloudyWithRain
  /// 구름많고 눈
  MidMostlyCloudyWithSnow
  /// 구름많고 비/눈
  MidMostlyCloudyWithRainSnow
  /// 구름많고 소나기
  MidMostlyCloudyWithShower
  /// 흐림
  MidOvercast
  /// 흐리고 비
  MidOvercastWithRain
  /// 흐리고 눈
  MidOvercastWithSnow
  /// 흐리고 비/눈
  MidOvercastWithRainSnow
  /// 흐리고 소나기
  MidOvercastWithShower
}

/// 중기예보 날씨 한국어 문자열을 파싱한다.
pub fn parse_mid_weather(text: String) -> Result(MidWeather, Nil) {
  case text {
    "맑음" -> Ok(MidClear)
    "구름많음" -> Ok(MidMostlyCloudy)
    "구름많고 비" -> Ok(MidMostlyCloudyWithRain)
    "구름많고 눈" -> Ok(MidMostlyCloudyWithSnow)
    "구름많고 비/눈" -> Ok(MidMostlyCloudyWithRainSnow)
    "구름많고 소나기" -> Ok(MidMostlyCloudyWithShower)
    "흐림" -> Ok(MidOvercast)
    "흐리고 비" -> Ok(MidOvercastWithRain)
    "흐리고 눈" -> Ok(MidOvercastWithSnow)
    "흐리고 비/눈" -> Ok(MidOvercastWithRainSnow)
    "흐리고 소나기" -> Ok(MidOvercastWithShower)
    _ -> Error(Nil)
  }
}
