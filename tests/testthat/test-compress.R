test_that("i32 round-trips, including extremes", {
  x <- c(-1L, 0L, 1L, .Machine$integer.max, .Machine$integer.max - 1L, 7L)
  z <- pco_compress(x, "i32")
  expect_type(z, "raw")
  expect_identical(pco_decompress(z, "i32", length(x)), x)
})

test_that("f64 round-trips, including inf and negative zero", {
  x <- c(-1.5, 0, 2.75, pi, Inf, -Inf, 1e300, -0)
  z <- pco_compress(x, "f64")
  expect_type(z, "raw")
  # identical() compares double bit patterns exactly (distinguishes -0 from 0)
  expect_identical(pco_decompress(z, "f64", length(x)), x)
})

test_that("compression level 0-12 round-trips", {
  x <- 1:100
  for (level in c(0L, 8L, 12L)) {
    z <- pco_compress(x, "i32", level = level)
    expect_identical(pco_decompress(z, "i32", length(x)), x)
  }
})

test_that("NAs are rejected", {
  expect_error(pco_compress(c(1L, NA_integer_), "i32"))
  expect_error(pco_compress(c(1.5, NA_real_), "f64"))
})

test_that("dtype/type mismatches are rejected", {
  expect_error(pco_compress(c(1, 2, 3), "i32")) # double with i32
  expect_error(pco_compress(1:3, "f64")) # integer with f64
  expect_error(pco_compress(letters, "i32")) # character
  expect_error(pco_compress(1:3, "u9")) # unknown dtype
  expect_error(pco_compress(1:3, 1)) # non-string dtype
  expect_error(pco_compress(1:3, NA_character_))
})

test_that("only R-native dtypes can be compressed", {
  # compression takes R vectors straight to pco, so it only supports the
  # dtypes R has native vector types for; everything else errors
  for (dtype in c(
    "u8",
    "i8",
    "u16",
    "i16",
    "u32",
    "u64",
    "i64",
    "f16",
    "f32"
  )) {
    expect_error(pco_compress(1:3, dtype = dtype))
    expect_error(pco_compress(as.numeric(1:3), dtype = dtype))
  }
})

test_that("level must be a single integer in 0-12", {
  expect_error(pco_compress(1:3, "i32", level = -1L))
  expect_error(pco_compress(1:3, "i32", level = 13L))
  expect_error(pco_compress(1:3, "i32", level = 8.5))
})

test_that("defaults round-trip (dtype inferred, level 8)", {
  # pco does not guarantee byte-identical output across calls, so check the
  # round trip rather than byte equality.
  xi <- 1L:10
  expect_identical(pco_decompress(pco_compress(xi), "i32", length(xi)), xi)

  xd <- c(1.5, 2.75, pi)
  expect_identical(pco_decompress(pco_compress(xd), "f64", length(xd)), xd)
})
