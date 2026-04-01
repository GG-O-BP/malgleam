import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/option.{None, Some}
import malgleam/mid_term
import malgleam/region
import malgleam/weather

pub fn mid_fcst_request_test() {
  let req =
    mid_term.mid_fcst(
      service_key: "key",
      station: region.seoul_incheon_gyeonggi,
      forecast_time: "202401010600",
    )
  assert req.scheme == http.Http
  assert req.host == "apis.data.go.kr"
  assert req.path == "/1360000/MidFcstInfoService/getMidFcst"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "stnId", "109")
  assert has_param(params, "tmFc", "202401010600")
}

pub fn mid_land_fcst_request_test() {
  let req =
    mid_term.mid_land_fcst(
      service_key: "key",
      region: region.land_seoul_incheon_gyeonggi,
      forecast_time: "202401010600",
    )
  assert req.path == "/1360000/MidFcstInfoService/getMidLandFcst"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "regId", "11B00000")
}

pub fn mid_ta_request_test() {
  let req =
    mid_term.mid_ta(
      service_key: "key",
      region: region.temp_seoul,
      forecast_time: "202401010600",
    )
  assert req.path == "/1360000/MidFcstInfoService/getMidTa"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "regId", "11B10101")
}

pub fn mid_sea_fcst_request_test() {
  let req =
    mid_term.mid_sea_fcst(
      service_key: "key",
      region: region.sea_west_central,
      forecast_time: "202401010600",
    )
  assert req.path == "/1360000/MidFcstInfoService/getMidSeaFcst"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "regId", "12A20000")
}

pub fn decode_mid_fcst_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"wfSv\":\"이번 주 전반에는 맑겠으나 후반에는 흐리겠습니다.\"}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(outlook) = mid_term.decode_mid_fcst(resp)
  assert outlook.forecast_text == "이번 주 전반에는 맑겠으나 후반에는 흐리겠습니다."
}

pub fn decode_mid_land_fcst_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"regId\":\"11B00000\","
    <> "\"rnSt4Am\":20,\"rnSt4Pm\":30,\"wf4Am\":\"맑음\",\"wf4Pm\":\"구름많음\","
    <> "\"rnSt5Am\":10,\"rnSt5Pm\":10,\"wf5Am\":\"맑음\",\"wf5Pm\":\"맑음\","
    <> "\"rnSt6Am\":40,\"rnSt6Pm\":60,\"wf6Am\":\"구름많음\",\"wf6Pm\":\"흐리고 비\","
    <> "\"rnSt7Am\":30,\"rnSt7Pm\":20,\"wf7Am\":\"구름많음\",\"wf7Pm\":\"맑음\","
    <> "\"rnSt8\":10,\"wf8\":\"맑음\","
    <> "\"rnSt9\":20,\"wf9\":\"구름많음\","
    <> "\"rnSt10\":30,\"wf10\":\"흐림\"}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(forecast) = mid_term.decode_mid_land_fcst(resp)
  assert forecast.reg_id == "11B00000"

  let assert [day4, day5, _, _, day8, _, day10] = forecast.days
  assert day4.day == 4
  assert day4.rain_am == Some(20)
  assert day4.rain_pm == Some(30)
  assert day4.weather_am == Some(weather.MidClear)
  assert day4.weather_pm == Some(weather.MidMostlyCloudy)
  assert day4.rain == None

  assert day5.rain_am == Some(10)
  assert day8.day == 8
  assert day8.rain == Some(10)
  assert day8.rain_am == None
  assert day8.weather == Some(weather.MidClear)

  assert day10.day == 10
  assert day10.weather == Some(weather.MidOvercast)
}

pub fn decode_mid_ta_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"regId\":\"11B10101\","
    <> "\"taMin4\":2,\"taMin4Low\":0,\"taMin4High\":4,\"taMax4\":10,\"taMax4Low\":8,\"taMax4High\":12,"
    <> "\"taMin5\":3,\"taMin5Low\":1,\"taMin5High\":5,\"taMax5\":11,\"taMax5Low\":9,\"taMax5High\":13,"
    <> "\"taMin6\":1,\"taMin6Low\":-1,\"taMin6High\":3,\"taMax6\":9,\"taMax6Low\":7,\"taMax6High\":11,"
    <> "\"taMin7\":0,\"taMin7Low\":-2,\"taMin7High\":2,\"taMax7\":8,\"taMax7Low\":6,\"taMax7High\":10,"
    <> "\"taMin8\":2,\"taMin8Low\":0,\"taMin8High\":4,\"taMax8\":10,\"taMax8Low\":8,\"taMax8High\":12,"
    <> "\"taMin9\":3,\"taMin9Low\":1,\"taMin9High\":5,\"taMax9\":11,\"taMax9Low\":9,\"taMax9High\":13,"
    <> "\"taMin10\":4,\"taMin10Low\":2,\"taMin10High\":6,\"taMax10\":12,\"taMax10Low\":10,\"taMax10High\":14}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(forecast) = mid_term.decode_mid_ta(resp)
  assert forecast.reg_id == "11B10101"
  let assert [day4, ..] = forecast.days
  assert day4.day == 4
  assert day4.min_temp == 2
  assert day4.max_temp == 10
}

pub fn decode_mid_sea_fcst_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"regId\":\"12A20000\","
    <> "\"wf4Am\":\"맑음\",\"wf4Pm\":\"구름많음\","
    <> "\"wh4AAm\":0.5,\"wh4BAm\":1.0,\"wh4APm\":0.5,\"wh4BPm\":1.5,"
    <> "\"wf5Am\":\"흐림\",\"wf5Pm\":\"흐리고 비\","
    <> "\"wh5AAm\":1.0,\"wh5BAm\":2.0,\"wh5APm\":1.5,\"wh5BPm\":2.5,"
    <> "\"wf6Am\":\"맑음\",\"wf6Pm\":\"맑음\","
    <> "\"wh6AAm\":0.5,\"wh6BAm\":1.0,\"wh6APm\":0.5,\"wh6BPm\":1.0,"
    <> "\"wf7Am\":\"구름많음\",\"wf7Pm\":\"구름많음\","
    <> "\"wh7AAm\":1.0,\"wh7BAm\":1.5,\"wh7APm\":1.0,\"wh7BPm\":1.5,"
    <> "\"wf8\":\"맑음\",\"wh8A\":0.5,\"wh8B\":1.0,"
    <> "\"wf9\":\"흐림\",\"wh9A\":1.0,\"wh9B\":2.0,"
    <> "\"wf10\":\"구름많고 비\",\"wh10A\":1.5,\"wh10B\":3.0}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(forecast) = mid_term.decode_mid_sea_fcst(resp)
  assert forecast.reg_id == "12A20000"

  let assert [day4, _, _, _, day8, _, day10] = forecast.days
  // Day 4: AM/PM
  assert day4.day == 4
  assert day4.weather_am == Some(weather.MidClear)
  assert day4.weather_pm == Some(weather.MidMostlyCloudy)
  assert day4.wave_min_am == Some(0.5)
  assert day4.wave_max_am == Some(1.0)
  assert day4.weather == None
  assert day4.wave_min == None

  // Day 8: daily
  assert day8.day == 8
  assert day8.weather == Some(weather.MidClear)
  assert day8.wave_min == Some(0.5)
  assert day8.wave_max == Some(1.0)
  assert day8.weather_am == None
  assert day8.wave_min_am == None

  // Day 10: daily
  assert day10.weather == Some(weather.MidMostlyCloudyWithRain)
}

fn has_param(
  params: List(#(String, String)),
  key: String,
  value: String,
) -> Bool {
  case params {
    [] -> False
    [#(k, v), ..] if k == key && v == value -> True
    [_, ..rest] -> has_param(rest, key, value)
  }
}
