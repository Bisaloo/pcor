#' @useDynLib rpcodec, .registration = TRUE
#' @keywords internal
NULL

# Dtypes pco can decompress (f16 is not supported on the R side).
.pco_decompress_dtypes <- c(
  "u8",
  "i8",
  "u16",
  "i16",
  "u32",
  "i32",
  "f32",
  "u64",
  "i64",
  "f64"
)

# Dtypes R can pass to pco without a conversion: these map to R's native
# integer/double vector layouts, so they are the only ones pco_compress
# accepts.
.pco_compress_dtypes <- c("i32", "f64")

#' Compress a numeric vector with pcodec
#'
#' @param x An `integer` (for dtype `"i32"`) or `double` (for `"f64"`)
#'   vector, without any `NA`s (pcodec has no null support).
#' @param dtype `"i32"` (R `integer`) or `"f64"` (R `double`), matching the
#'   type of `x`. If omitted, inferred from `x` (`"i32"` for `integer`,
#'   `"f64"` for `double`).
#' @param level Compression level from 0 to 12. Higher levels compress more
#'   but are slower. Default is 8.
#'
#' @returns A raw vector of the compressed bytes.
#'
#' @export
#'
#' @examples
#' comp <- pco_compress(c(3L, 5L, 2L, 10L, 15L), dtype = "i32")
#' is.raw(comp)
pco_compress <- function(x, dtype = c("i32", "f64"), level = 8L) {
  if (missing(dtype)) {
    dtype <- if (typeof(x) == "integer") "i32" else "f64"
  }
  dtype <- match.arg(dtype, .pco_compress_dtypes)
  want <- if (dtype == "i32") "integer" else "double"
  if (typeof(x) != want) {
    stop(
      sprintf(
        "x must be a %s vector for dtype '%s' (got %s)",
        want,
        dtype,
        typeof(x)
      ),
      call. = FALSE
    )
  }
  if (anyNA(x)) {
    stop("pcodec compression is incompatible with NAs", call. = FALSE)
  }
  if (!is.integer(level) || length(level) != 1L || level < 0L || level > 12L) {
    stop("level must be a single integer from 0 to 12", call. = FALSE)
  }
  .Call("pcodec_compress", x, dtype, level)
}

#' Decompress bytes produced by [pco_compress()]
#'
#' @param compressed A raw vector from [pco_compress()].
#' @param dtype The dtype the data was compressed with. Must be one of
#'   `"u8"`, `"i8"`, `"u16"`, `"i16"`, `"u32"`, `"i32"`, `"f32"`, `"u64"`,
#'   `"i64"`, `"f64"`. [pco_compress()] only produces `"i32"` and `"f64"`,
#'   but [pco_decompress()] also handles archives created by other pcodec
#'   bindings or the `pco` Rust crate.
#' @param n Length of the original vector.
#'
#' @returns An R `integer` vector of length `n` when the data fits R's
#'   32-bit integers (always for `"i8"`/`"u8"`/`"i16"`/`"u16"`/`"i32"`, and
#'   for `"u32"`/`"i64"`/`"u64"` when every value is in range), otherwise a
#'   `double` vector (always for `"f32"`/`"f64"`).
#'
#' @export
#'
#' @examples
#' x <- c(3L, 5L, 2L, 10L, 15L)
#' comp <- pco_compress(x, dtype = "i32")
#' pco_decompress(comp, dtype = "i32", n = length(x))
pco_decompress <- function(compressed, dtype = c("i32", "f64"), n) {
  dtype <- match.arg(dtype, .pco_decompress_dtypes)
  if (!is.raw(compressed)) {
    stop("compressed must be raw", call. = FALSE)
  }
  .Call("pcodec_decompress", compressed, dtype, as.integer(n))
}
