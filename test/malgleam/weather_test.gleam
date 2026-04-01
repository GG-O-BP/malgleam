import malgleam/weather

pub fn parse_sky_test() {
  assert weather.parse_sky("1") == Ok(weather.Clear)
  assert weather.parse_sky("3") == Ok(weather.MostlyCloudy)
  assert weather.parse_sky("4") == Ok(weather.Overcast)
  assert weather.parse_sky("2") == Error(Nil)
  assert weather.parse_sky("0") == Error(Nil)
}

pub fn parse_precipitation_type_test() {
  assert weather.parse_precipitation_type("0") == Ok(weather.NoPrecipitation)
  assert weather.parse_precipitation_type("1") == Ok(weather.Rain)
  assert weather.parse_precipitation_type("2") == Ok(weather.RainAndSnow)
  assert weather.parse_precipitation_type("3") == Ok(weather.Snow)
  assert weather.parse_precipitation_type("4") == Ok(weather.Shower)
  assert weather.parse_precipitation_type("5") == Ok(weather.Drizzle)
  assert weather.parse_precipitation_type("6")
    == Ok(weather.DrizzleAndSnowDrift)
  assert weather.parse_precipitation_type("7") == Ok(weather.SnowDrift)
  assert weather.parse_precipitation_type("8") == Error(Nil)
}

pub fn wind_direction_from_degrees_test() {
  assert weather.wind_direction_from_degrees(0.0) == weather.N
  assert weather.wind_direction_from_degrees(90.0) == weather.E
  assert weather.wind_direction_from_degrees(180.0) == weather.S
  assert weather.wind_direction_from_degrees(270.0) == weather.W
  assert weather.wind_direction_from_degrees(339.0) == weather.NNW
  assert weather.wind_direction_from_degrees(165.0) == weather.SSE
  assert weather.wind_direction_from_degrees(360.0) == weather.N
}

pub fn parse_forecast_type_test() {
  assert weather.parse_forecast_type("ODAM")
    == Ok(weather.UltraShortObservation)
  assert weather.parse_forecast_type("VSRT") == Ok(weather.UltraShortForecast)
  assert weather.parse_forecast_type("SHRT") == Ok(weather.ShortForecast)
  assert weather.parse_forecast_type("UNKNOWN") == Error(Nil)
}

pub fn forecast_type_to_string_test() {
  assert weather.forecast_type_to_string(weather.UltraShortObservation)
    == "ODAM"
  assert weather.forecast_type_to_string(weather.UltraShortForecast) == "VSRT"
  assert weather.forecast_type_to_string(weather.ShortForecast) == "SHRT"
}

pub fn parse_mid_weather_test() {
  assert weather.parse_mid_weather("맑음") == Ok(weather.MidClear)
  assert weather.parse_mid_weather("구름많음") == Ok(weather.MidMostlyCloudy)
  assert weather.parse_mid_weather("구름많고 비")
    == Ok(weather.MidMostlyCloudyWithRain)
  assert weather.parse_mid_weather("흐림") == Ok(weather.MidOvercast)
  assert weather.parse_mid_weather("흐리고 눈") == Ok(weather.MidOvercastWithSnow)
  assert weather.parse_mid_weather("흐리고 소나기")
    == Ok(weather.MidOvercastWithShower)
  assert weather.parse_mid_weather("알 수 없음") == Error(Nil)
}
