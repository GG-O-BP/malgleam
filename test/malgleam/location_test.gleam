import malgleam/location

pub fn seoul_constant_test() {
  assert location.nx(location.seoul) == 60
  assert location.ny(location.seoul) == 127
}

pub fn busan_constant_test() {
  assert location.nx(location.busan) == 98
  assert location.ny(location.busan) == 76
}

pub fn from_grid_test() {
  let loc = location.from_grid(nx: 55, ny: 127)
  assert location.nx(loc) == 55
  assert location.ny(loc) == 127
}

pub fn from_coords_seoul_test() {
  // 서울시청 좌표 → 격자 (60, 127)
  let loc = location.from_coords(lat: 37.5665, lng: 126.978)
  assert location.nx(loc) == 60
  assert location.ny(loc) == 127
}

pub fn from_coords_busan_test() {
  // 부산시청 좌표 → 격자 (98, 76)
  let loc = location.from_coords(lat: 35.1796, lng: 129.0756)
  assert location.nx(loc) == 98
  assert location.ny(loc) == 76
}

pub fn from_coords_jeju_test() {
  // 제주시 좌표 → 격자 (53, 38)
  let loc = location.from_coords(lat: 33.4996, lng: 126.5312)
  assert location.nx(loc) == 53
  assert location.ny(loc) == 38
}
