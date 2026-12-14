test_that("i32 round-trips, including extremes", {
  x <- c(-1L, 0L, 1L, .Machine$integer.max, .Machine$integer.max - 1L, 7L)
  z <- pco_compress(x)
  expect_type(z, "raw")
  expect_identical(pco_decompress(z, length(x)), x)
})

test_that("f64 round-trips, including inf and negative zero", {
  x <- c(-1.5, 0, 2.75, pi, Inf, -Inf, 1e300, -0)
  z <- pco_compress(x)
  expect_type(z, "raw")
  # identical() compares double bit patterns exactly (distinguishes -0 from 0)
  expect_identical(pco_decompress(z, length(x)), x)
})

test_that("compression level 0-12 round-trips", {
  x <- 1:100
  for (level in c(0L, 8L, 12L)) {
    z <- pco_compress(x, level = level)
    expect_identical(pco_decompress(z, length(x)), x)
  }
})

test_that("NAs are rejected", {
  expect_error(pco_compress(c(1L, NA_integer_)))
  expect_error(pco_compress(c(1.5, NA_real_)))
})

test_that("large n are truncated correctly", {
  x <- rep(1:10, 1e3)
  z <- pco_compress(x)
  expect_true(length(z) < length(x))
  expect_identical(pco_decompress(z, length(x) + 100), x)
})
