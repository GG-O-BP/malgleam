import malgleam/error

pub fn parse_error_code_test() {
  assert error.parse_error_code("00") == error.UnknownError
  assert error.parse_error_code("01") == error.ApplicationError
  assert error.parse_error_code("02") == error.DbError
  assert error.parse_error_code("03") == error.NoDataError
  assert error.parse_error_code("04") == error.HttpError
  assert error.parse_error_code("05") == error.ServiceTimeOut
  assert error.parse_error_code("10") == error.InvalidRequestParameter
  assert error.parse_error_code("11") == error.NoMandatoryParameter
  assert error.parse_error_code("12") == error.NoOpenApiService
  assert error.parse_error_code("20") == error.ServiceAccessDenied
  assert error.parse_error_code("21") == error.DisabledServiceKey
  assert error.parse_error_code("22") == error.RequestLimitExceeded
  assert error.parse_error_code("30") == error.UnregisteredServiceKey
  assert error.parse_error_code("31") == error.ExpiredServiceKey
  assert error.parse_error_code("32") == error.UnregisteredIp
  assert error.parse_error_code("33") == error.UnsignedCall
  assert error.parse_error_code("99") == error.UnknownError
  assert error.parse_error_code("42") == error.UnknownError
}
