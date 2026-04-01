import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/list
import malgleam/error
import malgleam/location
import malgleam/short_term
import malgleam/weather

pub fn ultra_srt_ncst_request_test() {
  let req =
    short_term.ultra_srt_ncst(
      service_key: "test-key",
      location: location.seoul,
      base_date: "20240101",
      base_time: "0600",
    )
  assert req.scheme == http.Http
  assert req.host == "apis.data.go.kr"
  assert req.path == "/1360000/VilageFcstInfoService_2.0/getUltraSrtNcst"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "serviceKey", "test-key")
  assert has_param(params, "dataType", "JSON")
  assert has_param(params, "base_date", "20240101")
  assert has_param(params, "base_time", "0600")
  assert has_param(params, "nx", "60")
  assert has_param(params, "ny", "127")
}

pub fn vilage_fcst_request_test() {
  let req =
    short_term.vilage_fcst(
      service_key: "key",
      location: location.busan,
      base_date: "20240101",
      base_time: "0500",
    )
  assert req.path == "/1360000/VilageFcstInfoService_2.0/getVilageFcst"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "nx", "98")
  assert has_param(params, "ny", "76")
}

pub fn fcst_version_request_test() {
  let req =
    short_term.fcst_version(
      service_key: "key",
      forecast_type: weather.ShortForecast,
      base_datetime: "202401010500",
    )
  assert req.path == "/1360000/VilageFcstInfoService_2.0/getFcstVersion"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "ftype", "SHRT")
  assert has_param(params, "basedatetime", "202401010500")
}

pub fn with_rows_test() {
  let req =
    short_term.vilage_fcst("key", location.seoul, "20240101", "0500")
    |> short_term.with_rows(100)
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "numOfRows", "100")
}

pub fn with_page_test() {
  let req =
    short_term.vilage_fcst("key", location.seoul, "20240101", "0500")
    |> short_term.with_page(3)
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "pageNo", "3")
}

pub fn decode_ultra_srt_ncst_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"T1H\",\"nx\":55,\"ny\":127,\"obsrValue\":\"3.2\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"RN1\",\"nx\":55,\"ny\":127,\"obsrValue\":\"0\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"UUU\",\"nx\":55,\"ny\":127,\"obsrValue\":\"-1.5\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"VVV\",\"nx\":55,\"ny\":127,\"obsrValue\":\"2.3\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"REH\",\"nx\":55,\"ny\":127,\"obsrValue\":\"65\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"PTY\",\"nx\":55,\"ny\":127,\"obsrValue\":\"0\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"VEC\",\"nx\":55,\"ny\":127,\"obsrValue\":\"270\"},"
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0600\",\"category\":\"WSD\",\"nx\":55,\"ny\":127,\"obsrValue\":\"3.4\"}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"8\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(obs) = short_term.decode_ultra_srt_ncst(resp)
  assert obs.temperature == 3.2
  assert obs.rainfall == 0.0
  assert obs.humidity == 65
  assert obs.precipitation_type == weather.NoPrecipitation
  assert obs.wind_u == -1.5
  assert obs.wind_v == 2.3
  assert obs.wind_direction == weather.W
  assert obs.wind_speed == 3.4
  assert obs.base_date == "20240101"
}

pub fn decode_vilage_fcst_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"baseDate\":\"20240101\",\"baseTime\":\"0500\",\"category\":\"TMP\",\"fcstDate\":\"20240101\",\"fcstTime\":\"0600\",\"fcstValue\":\"21\",\"nx\":55,\"ny\":127}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok([item]) = short_term.decode_vilage_fcst(resp)
  assert item.category == "TMP"
  assert item.fcst_value == "21"
  assert item.fcst_date == "20240101"
}

pub fn decode_error_response_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"10\",\"resultMsg\":\"INVALID_REQUEST_PARAMETER_ERROR\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":[]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"0\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Error(error.ApiServiceError(code, _msg)) =
    short_term.decode_vilage_fcst(resp)
  assert code == error.InvalidRequestParameter
}

pub fn decode_fcst_version_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"filetype\":\"ODAM\",\"version\":\"20240101092217\"},"
    <> "{\"filetype\":\"VSRT\",\"version\":\"20240101093000\"},"
    <> "{\"filetype\":\"SHRT\",\"version\":\"20240101050000\"}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"3\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(versions) = short_term.decode_fcst_version(resp)
  let assert [v1, v2, v3] = versions
  assert v1.file_type == weather.UltraShortObservation
  assert v1.version == "20240101092217"
  assert v2.file_type == weather.UltraShortForecast
  assert v3.file_type == weather.ShortForecast
}

pub fn parse_sky_helper_test() {
  let item =
    short_term.ForecastItem(
      base_date: "20240101",
      base_time: "0500",
      fcst_date: "20240101",
      fcst_time: "0600",
      category: "SKY",
      fcst_value: "1",
      nx: 60,
      ny: 127,
    )
  assert short_term.parse_sky(item) == Ok(weather.Clear)

  let not_sky = short_term.ForecastItem(..item, category: "TMP")
  assert short_term.parse_sky(not_sky) == Error(Nil)
}

pub fn parse_float_value_helper_test() {
  let item =
    short_term.ForecastItem(
      base_date: "20240101",
      base_time: "0500",
      fcst_date: "20240101",
      fcst_time: "0600",
      category: "TMP",
      fcst_value: "21",
      nx: 60,
      ny: 127,
    )
  assert short_term.parse_float_value(item) == Ok(21.0)

  let float_item = short_term.ForecastItem(..item, fcst_value: "-3.5")
  assert short_term.parse_float_value(float_item) == Ok(-3.5)
}

pub fn group_by_time_test() {
  let items = [
    short_term.ForecastItem(
      "20240101",
      "0500",
      "20240101",
      "0600",
      "TMP",
      "21",
      60,
      127,
    ),
    short_term.ForecastItem(
      "20240101",
      "0500",
      "20240101",
      "0600",
      "SKY",
      "1",
      60,
      127,
    ),
    short_term.ForecastItem(
      "20240101",
      "0500",
      "20240101",
      "0900",
      "TMP",
      "25",
      60,
      127,
    ),
  ]
  let groups = short_term.group_by_time(items)
  let assert [#("20240101", "0600", g1), #("20240101", "0900", g2)] = groups
  assert list.length(g1) == 2
  assert list.length(g2) == 1
}

pub fn decode_invalid_json_test() {
  let resp = response.new(200) |> response.set_body("not json")
  let assert Error(error.UnexpectedResponse(_)) =
    short_term.decode_vilage_fcst(resp)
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
