test_that("i32 payload decompresses to an integer vector", {
  expect_identical(
    pco_decompress(payload("i32"), "i32", 8),
    c(
      -1L,
      0L,
      1L,
      .Machine$integer.max,
      .Machine$integer.max - 1L,
      42L,
      43L,
      44L
    )
  )
})

test_that("f64 payload decompresses to a double vector", {
  x <- pco_decompress(payload("f64"), "f64", 8)
  expect_type(x, "double")
  expect_equal(x, c(-1.5, 0, 2.75, pi, -0.001, 1e300, -1e-300, 42))
})

test_that("n = 0 decompresses an empty archive", {
  expect_identical(pco_decompress(payload("empty_i32"), "i32", 0), integer(0))
})

test_that("u32 payload widens to double when a value does not fit an R integer", {
  # the payload contains 1u, 4294967295u, 0u, 4294967294u; the two large
  # values exceed .Machine$integer.max, so the vector comes back as double
  x <- pco_decompress(payload("u32"), "u32", 4)
  expect_type(x, "double")
  expect_equal(x, c(1, 4294967295, 0, 4294967294))
})

test_that("f32 payload decompresses to a double vector (rounded to f32)", {
  x <- pco_decompress(payload("f32"), "f32", 4)
  expect_type(x, "double")
  expect_equal(
    x,
    c(
      3.1415927410125732, # f32's nearest value to pi
      1.000000013351432e-10, # f32's nearest value to 1e-10
      7.5, # exactly representable in f32
      1e10 # exactly representable in f32
    )
  )
})

test_that("mismatched n errors", {
  expect_error(pco_decompress(payload("i32"), "i32", 5))
  expect_error(pco_decompress(payload("i32"), "i32", 9))
})

test_that("wrong dtype errors (dtype is validated against the archive)", {
  expect_error(pco_decompress(payload("i32"), "f64", 8))
})

test_that("decompress input validation", {
  expect_error(pco_decompress(1:3, "i32", 3)) # not raw
  expect_error(pco_decompress(payload("i32"), "u9", 8)) # unknown dtype
  expect_error(pco_decompress(payload("i32"), "f16", 8)) # f16 unsupported
  expect_error(pco_decompress(payload("i32"), "i32", -1))
})
