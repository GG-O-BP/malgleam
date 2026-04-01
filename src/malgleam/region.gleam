//// 중기예보 지역/지점 코드.
//// 4가지 opaque 타입으로 잘못된 코드를 전달할 수 없게 한다.

// ---------------------------------------------------------------------------
// StationId — getMidFcst (중기전망조회)용
// ---------------------------------------------------------------------------

/// 중기전망조회 지점번호.
pub opaque type StationId {
  StationId(code: String)
}

/// StationId를 API 요청용 문자열로 변환한다.
pub fn station_id_to_string(id: StationId) -> String {
  id.code
}

/// 전국
pub const nationwide = StationId(code: "108")

/// 서울, 인천, 경기도
pub const seoul_incheon_gyeonggi = StationId(code: "109")

/// 강원도
pub const gangwon = StationId(code: "105")

/// 충청북도
pub const chungbuk = StationId(code: "131")

/// 대전, 세종, 충청남도
pub const daejeon_sejong_chungnam = StationId(code: "133")

/// 대구, 경상북도
pub const daegu_gyeongbuk = StationId(code: "143")

/// 전북특별자치도
pub const jeonbuk = StationId(code: "146")

/// 광주, 전라남도
pub const gwangju_jeonnam = StationId(code: "156")

/// 부산, 울산, 경상남도
pub const busan_ulsan_gyeongnam = StationId(code: "159")

/// 제주도
pub const jeju = StationId(code: "184")

// ---------------------------------------------------------------------------
// LandRegionId — getMidLandFcst (중기육상예보조회)용
// ---------------------------------------------------------------------------

/// 중기육상예보 구역코드.
pub opaque type LandRegionId {
  LandRegionId(code: String)
}

/// LandRegionId를 API 요청용 문자열로 변환한다.
pub fn land_region_id_to_string(id: LandRegionId) -> String {
  id.code
}

/// 서울, 인천, 경기도
pub const land_seoul_incheon_gyeonggi = LandRegionId(code: "11B00000")

/// 강원도 영서
pub const land_gangwon_yeongseo = LandRegionId(code: "11D10000")

/// 강원도 영동
pub const land_gangwon_yeongdong = LandRegionId(code: "11D20000")

/// 충청북도
pub const land_chungbuk = LandRegionId(code: "11C10000")

/// 대전, 세종, 충청남도
pub const land_daejeon_sejong_chungnam = LandRegionId(code: "11C20000")

/// 전북특별자치도
pub const land_jeonbuk = LandRegionId(code: "11F10000")

/// 광주, 전라남도
pub const land_gwangju_jeonnam = LandRegionId(code: "11F20000")

/// 대구, 경상북도
pub const land_daegu_gyeongbuk = LandRegionId(code: "11H10000")

/// 부산, 울산, 경상남도
pub const land_busan_ulsan_gyeongnam = LandRegionId(code: "11H20000")

/// 제주도
pub const land_jeju = LandRegionId(code: "11G00000")

// ---------------------------------------------------------------------------
// TempRegionId — getMidTa (중기기온조회)용
// ---------------------------------------------------------------------------

/// 중기기온예보 구역코드.
pub opaque type TempRegionId {
  TempRegionId(code: String)
}

/// TempRegionId를 API 요청용 문자열로 변환한다.
pub fn temp_region_id_to_string(id: TempRegionId) -> String {
  id.code
}

pub const temp_seoul = TempRegionId(code: "11B10101")

pub const temp_incheon = TempRegionId(code: "11B20201")

pub const temp_suwon = TempRegionId(code: "11B20601")

pub const temp_paju = TempRegionId(code: "11B20305")

pub const temp_chuncheon = TempRegionId(code: "11D10301")

pub const temp_wonju = TempRegionId(code: "11D10401")

pub const temp_gangneung = TempRegionId(code: "11D20501")

pub const temp_cheongju = TempRegionId(code: "11C10301")

pub const temp_seosan = TempRegionId(code: "11C20101")

pub const temp_daejeon = TempRegionId(code: "11C20401")

pub const temp_sejong = TempRegionId(code: "11C20404")

pub const temp_jeonju = TempRegionId(code: "11F10201")

pub const temp_gwangju = TempRegionId(code: "11F20501")

pub const temp_yeosu = TempRegionId(code: "11F20401")

pub const temp_jeju = TempRegionId(code: "11G00201")

pub const temp_seogwipo = TempRegionId(code: "11G00401")

pub const temp_pohang = TempRegionId(code: "11H10201")

pub const temp_andong = TempRegionId(code: "11H10501")

pub const temp_daegu = TempRegionId(code: "11H10701")

pub const temp_ulsan = TempRegionId(code: "11H20101")

pub const temp_busan = TempRegionId(code: "11H20201")

pub const temp_changwon = TempRegionId(code: "11H20301")

pub const temp_gunsan = TempRegionId(code: "21F10501")

pub const temp_mokpo = TempRegionId(code: "21F20801")

// ---------------------------------------------------------------------------
// SeaRegionId — getMidSeaFcst (중기해상예보조회)용
// ---------------------------------------------------------------------------

/// 중기해상예보 구역코드.
pub opaque type SeaRegionId {
  SeaRegionId(code: String)
}

/// SeaRegionId를 API 요청용 문자열로 변환한다.
pub fn sea_region_id_to_string(id: SeaRegionId) -> String {
  id.code
}

/// 서해북부
pub const sea_west_north = SeaRegionId(code: "12A10000")

/// 서해중부
pub const sea_west_central = SeaRegionId(code: "12A20000")

/// 서해남부
pub const sea_west_south = SeaRegionId(code: "12A30000")

/// 남해서부
pub const sea_south_west = SeaRegionId(code: "12B10000")

/// 제주도
pub const sea_jeju = SeaRegionId(code: "12B10500")

/// 남해동부
pub const sea_south_east = SeaRegionId(code: "12B20000")

/// 동해남부
pub const sea_east_south = SeaRegionId(code: "12C10000")

/// 동해중부
pub const sea_east_central = SeaRegionId(code: "12C20000")

/// 동해북부
pub const sea_east_north = SeaRegionId(code: "12C30000")

/// 대화퇴
pub const sea_daewha = SeaRegionId(code: "12D00000")

/// 동중국해
pub const sea_east_china = SeaRegionId(code: "12E00000")

/// 규슈
pub const sea_kyushu = SeaRegionId(code: "12F00000")

/// 연해주
pub const sea_primorsky = SeaRegionId(code: "12G00000")
