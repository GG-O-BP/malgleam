import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/option.{None, Some}
import malgleam/area
import malgleam/living_index

pub fn freeze_idx_request_test() {
  let req =
    living_index.freeze_idx(
      service_key: "key",
      area: area.seoul,
      time: "2024030818",
    )
  assert req.scheme == http.Http
  assert req.host == "apis.data.go.kr"
  assert req.path == "/1360000/LivingWthrIdxServiceV2/getFreezeIdxV2"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "areaNo", "1100000000")
  assert has_param(params, "time", "2024030818")
}

pub fn uv_idx_request_test() {
  let req =
    living_index.uv_idx(
      service_key: "key",
      area: area.busan,
      time: "2024070618",
    )
  assert req.path == "/1360000/LivingWthrIdxServiceV2/getUVIdxV2"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "areaNo", "2600000000")
}

pub fn sen_ta_idx_request_test() {
  let req =
    living_index.sen_ta_idx(
      service_key: "key",
      area: area.seoul,
      time: "2024070618",
      request_code: area.Elderly,
    )
  assert req.path == "/1360000/LivingWthrIdxServiceV2/getSenTaIdxV2"
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "requestCode", "A41")
}

pub fn decode_uv_idx_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"code\":\"A07_1\",\"areaNo\":\"1100000000\",\"date\":\"2024070618\","
    <> "\"today\":null,\"tomorrow\":6,\"dayaftertomorrow\":7,\"twodaysaftertomorrow\":5}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(uv) = living_index.decode_uv_idx(resp)
  assert uv.code == "A07_1"
  assert uv.area_no == "1100000000"
  assert uv.today == None
  assert uv.tomorrow == Some(6)
  assert uv.day_after_tomorrow == Some(7)
  assert uv.two_days_after_tomorrow == Some(5)
}

pub fn with_rows_test() {
  let req =
    living_index.freeze_idx("key", area.seoul, "2024030818")
    |> living_index.with_rows(50)
  let assert Ok(params) = request.get_query(req)
  assert has_param(params, "numOfRows", "50")
}

pub fn decode_freeze_idx_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"code\":\"A08\",\"areaNo\":\"1100000000\",\"date\":\"2024030818\","
    <> "\"h1\":25,\"h2\":25,\"h3\":50,\"h6\":75,\"h12\":100,\"h78\":25}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(freeze) = living_index.decode_freeze_idx(resp)
  assert freeze.code == "A08"
  assert freeze.area_no == "1100000000"
  // find_hourly로 조회
  assert living_index.find_hourly(freeze.hourly, 1) == Some(25)
  assert living_index.find_hourly(freeze.hourly, 3) == Some(50)
  assert living_index.find_hourly(freeze.hourly, 12) == Some(100)
  assert living_index.find_hourly(freeze.hourly, 78) == Some(25)
}

pub fn decode_air_diffusion_idx_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"code\":\"A09\",\"areaNo\":\"1100000000\",\"date\":\"2024070618\","
    <> "\"h3\":25,\"h6\":50,\"h9\":75,\"h12\":100}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(air) = living_index.decode_air_diffusion_idx(resp)
  assert air.code == "A09"
  assert living_index.find_hourly(air.hourly, 3) == Some(25)
  assert living_index.find_hourly(air.hourly, 6) == Some(50)
  assert living_index.find_hourly(air.hourly, 9) == Some(75)
  assert living_index.find_hourly(air.hourly, 12) == Some(100)
  // 3시간 간격이 아닌 시간은 목록에 없음
  assert living_index.find_hourly(air.hourly, 1) == None
}

pub fn decode_sen_ta_idx_test() {
  let body =
    "{\"response\":{\"header\":{\"resultCode\":\"00\",\"resultMsg\":\"NORMAL_SERVICE\"},\"body\":{\"dataType\":\"JSON\",\"items\":{\"item\":["
    <> "{\"code\":\"A41\",\"areaNo\":\"1100000000\",\"date\":\"2024070618\","
    <> "\"h1\":28,\"h2\":29,\"h3\":30,\"h6\":32}"
    <> "]},\"numOfRows\":\"10\",\"pageNo\":\"1\",\"totalCount\":\"1\"}}}"

  let resp = response.new(200) |> response.set_body(body)
  let assert Ok(temp) = living_index.decode_sen_ta_idx(resp)
  assert temp.code == "A41"
  assert living_index.find_hourly(temp.hourly, 1) == Some(28)
  assert living_index.find_hourly(temp.hourly, 3) == Some(30)
  assert living_index.find_hourly(temp.hourly, 6) == Some(32)
}

pub fn find_hourly_missing_test() {
  let hourly = [
    living_index.HourlyValue(hour: 1, value: Some(25)),
    living_index.HourlyValue(hour: 2, value: None),
  ]
  assert living_index.find_hourly(hourly, 1) == Some(25)
  assert living_index.find_hourly(hourly, 2) == None
  assert living_index.find_hourly(hourly, 99) == None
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
