//// 내부 공용 유틸리티.
//// KMA JSON 응답 엔벨로프 디코딩 및 쿼리 파라미터 수정 헬퍼.

import gleam/dynamic/decode
import gleam/http
import gleam/http/request.{type Request}
import gleam/json
import gleam/list
import malgleam/error.{
  type ApiError, ApiServiceError, JsonDecodeError, UnexpectedResponse,
}

// ---------------------------------------------------------------------------
// JSON 응답 엔벨로프 디코딩
// ---------------------------------------------------------------------------

/// KMA 공통 응답 구조에서 아이템 리스트를 추출한다.
/// resultCode를 확인하고 "00"이 아니면 ApiServiceError를 반환한다.
pub fn decode_response_items(
  body: String,
  item_decoder: decode.Decoder(a),
) -> Result(List(a), ApiError) {
  let envelope_decoder = {
    use result_code <- decode.subfield(
      ["response", "header", "resultCode"],
      decode.string,
    )
    use result_msg <- decode.subfield(
      ["response", "header", "resultMsg"],
      decode.string,
    )
    use items <- decode.subfield(
      ["response", "body", "items", "item"],
      decode.list(item_decoder),
    )
    decode.success(#(result_code, result_msg, items))
  }

  case json.parse(body, envelope_decoder) {
    Ok(#("00", _, items)) -> Ok(items)
    Ok(#(code, msg, _)) ->
      Error(ApiServiceError(code: error.parse_error_code(code), message: msg))
    Error(json.UnableToDecode(errors)) ->
      Error(JsonDecodeError(message: decode_errors_to_string(errors)))
    Error(_) -> Error(UnexpectedResponse(body: body))
  }
}

/// KMA 공통 응답 구조에서 단일 아이템을 추출한다 (중기예보 등).
pub fn decode_response_single_item(
  body: String,
  item_decoder: decode.Decoder(a),
) -> Result(a, ApiError) {
  case decode_response_items(body, item_decoder) {
    Ok([first, ..]) -> Ok(first)
    Ok([]) -> Error(UnexpectedResponse(body: "No items in response"))
    Error(e) -> Error(e)
  }
}

fn decode_errors_to_string(errors: List(decode.DecodeError)) -> String {
  errors
  |> list.map(fn(e) { "expected " <> e.expected <> ", got " <> e.found })
  |> list.first
  |> fn(r) {
    case r {
      Ok(s) -> s
      Error(_) -> "decode error"
    }
  }
}

// ---------------------------------------------------------------------------
// 쿼리 파라미터 수정 헬퍼
// ---------------------------------------------------------------------------

/// Request의 쿼리 파라미터에서 특정 키를 교체한다.
pub fn update_query_param(
  req: Request(String),
  key: String,
  value: String,
) -> Request(String) {
  let params = case request.get_query(req) {
    Ok(pairs) -> pairs
    Error(_) -> []
  }
  let updated =
    params
    |> list.map(fn(pair) {
      case pair.0 == key {
        True -> #(key, value)
        False -> pair
      }
    })
  let final = case list.any(params, fn(p) { p.0 == key }) {
    True -> updated
    False -> list.append(updated, [#(key, value)])
  }
  request.set_query(req, final)
}

// ---------------------------------------------------------------------------
// 공용 요청 빌더 헬퍼
// ---------------------------------------------------------------------------

/// 기본 쿼리 파라미터(serviceKey, numOfRows, pageNo, dataType=JSON)를 포함한
/// 기본 요청을 만든다. KMA API는 http:// 를 사용한다.
pub fn base_request(
  host: String,
  path: String,
  key: String,
  extra_params: List(#(String, String)),
) -> Request(String) {
  let base_params = [
    #("serviceKey", key),
    #("numOfRows", "10"),
    #("pageNo", "1"),
    #("dataType", "JSON"),
  ]
  request.new()
  |> request.set_scheme(http.Http)
  |> request.set_host(host)
  |> request.set_path(path)
  |> request.set_body("")
  |> request.set_query(list.append(base_params, extra_params))
}
