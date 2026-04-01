//// 위치 타입 및 좌표 변환.
//// 주요 도시 상수와 Lambert Conformal Conic 투영을 제공한다.

import gleam/float
import gleam_community/maths

// ---------------------------------------------------------------------------
// Location 타입
// ---------------------------------------------------------------------------

/// 기상청 격자 좌표. 단기예보 계열 4개 엔드포인트에서 공통 사용.
pub opaque type Location {
  Location(nx: Int, ny: Int)
}

/// 격자 좌표를 직접 지정한다.
pub fn from_grid(nx nx: Int, ny ny: Int) -> Location {
  Location(nx: nx, ny: ny)
}

/// 위경도(WGS84)를 기상청 격자 좌표로 변환한다.
/// Lambert Conformal Conic 투영을 사용한다.
pub fn from_coords(lat lat: Float, lng lng: Float) -> Location {
  let #(x, y) = latlon_to_grid(lat, lng)
  Location(nx: x, ny: y)
}

/// 격자 X 좌표.
pub fn nx(location: Location) -> Int {
  location.nx
}

/// 격자 Y 좌표.
pub fn ny(location: Location) -> Int {
  location.ny
}

// ---------------------------------------------------------------------------
// 주요 도시 상수
// ---------------------------------------------------------------------------

pub const seoul = Location(nx: 60, ny: 127)

pub const busan = Location(nx: 98, ny: 76)

pub const daegu = Location(nx: 89, ny: 90)

pub const incheon = Location(nx: 55, ny: 124)

pub const gwangju = Location(nx: 58, ny: 74)

pub const daejeon = Location(nx: 67, ny: 100)

pub const ulsan = Location(nx: 102, ny: 84)

pub const sejong = Location(nx: 66, ny: 103)

pub const suwon = Location(nx: 60, ny: 121)

pub const jeju = Location(nx: 52, ny: 38)

pub const chuncheon = Location(nx: 73, ny: 134)

pub const cheongju = Location(nx: 69, ny: 107)

pub const jeonju = Location(nx: 63, ny: 89)

pub const changwon = Location(nx: 90, ny: 77)

pub const gangneung = Location(nx: 92, ny: 131)

pub const pohang = Location(nx: 102, ny: 94)

pub const yeosu = Location(nx: 73, ny: 66)

pub const mokpo = Location(nx: 50, ny: 67)

// ---------------------------------------------------------------------------
// Lambert Conformal Conic 투영 (기상청 격자 변환)
// ---------------------------------------------------------------------------

/// LCC 투영 상수
const re_km = 6371.00877

const grid_km = 5.0

const slat1_deg = 30.0

const slat2_deg = 60.0

const olon_deg = 126.0

const olat_deg = 38.0

const xo = 43.0

const yo = 136.0

/// 위경도 → 격자 좌표 변환.
fn latlon_to_grid(lat: Float, lon: Float) -> #(Int, Int) {
  let pi = maths.pi()
  let degrad = pi /. 180.0
  let re = re_km /. grid_km

  let slat1 = slat1_deg *. degrad
  let slat2 = slat2_deg *. degrad
  let olon = olon_deg *. degrad
  let olat = olat_deg *. degrad

  // sn = log(cos(slat1)/cos(slat2)) / log(tan(π/4+slat2/2)/tan(π/4+slat1/2))
  let sn = {
    let numerator =
      unwrap_float(maths.natural_logarithm(maths.cos(slat1) /. maths.cos(slat2)))
    let denominator =
      unwrap_float(maths.natural_logarithm(
        maths.tan(pi /. 4.0 +. slat2 /. 2.0)
        /. maths.tan(pi /. 4.0 +. slat1 /. 2.0),
      ))
    numerator /. denominator
  }

  // sf = pow(tan(π/4+slat1/2), sn) * cos(slat1) / sn
  let sf =
    unwrap_float(float.power(maths.tan(pi /. 4.0 +. slat1 /. 2.0), sn))
    *. maths.cos(slat1)
    /. sn

  // ro = re * sf / pow(tan(π/4+olat/2), sn)
  let ro =
    re
    *. sf
    /. unwrap_float(float.power(maths.tan(pi /. 4.0 +. olat /. 2.0), sn))

  // ra = re * sf / pow(tan(π/4+lat/2), sn)
  let ra =
    re
    *. sf
    /. unwrap_float(float.power(
      maths.tan(pi /. 4.0 +. lat *. degrad /. 2.0),
      sn,
    ))

  // theta = sn * (lon - olon), 정규화
  let theta = {
    let raw = lon *. degrad -. olon
    let normalized = case raw >. pi {
      True -> raw -. 2.0 *. pi
      False ->
        case raw <. float.negate(pi) {
          True -> raw +. 2.0 *. pi
          False -> raw
        }
    }
    normalized *. sn
  }

  let x = ra *. maths.sin(theta) +. xo
  let y = ro -. ra *. maths.cos(theta) +. yo

  #(float.truncate(x +. 0.5), float.truncate(y +. 0.5))
}

/// Result(Float, Nil)에서 안전하게 값을 추출한다.
/// LCC 계산에서 사용하는 입력은 항상 유효 범위 내이다.
fn unwrap_float(result: Result(Float, Nil)) -> Float {
  case result {
    Ok(v) -> v
    Error(_) -> 0.0
  }
}
