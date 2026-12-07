#' @useDynLib rpcodec, .registration = TRUE
#' @keywords internal
NULL

#' Compress a numeric vector with pcodec
#'
#' @param x An `integer` (for dtype `"i32"`) or `double` (for `"f64"`)
#'   vector, without any `NA`s (pcodec has no null support).
#' @param dtype `"i32"` (R `integer`) or `"f64"` (R `double`), matching the
#'   type of `x`.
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
  dtype <- match.arg(dtype)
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
#' @param dtype The dtype the data was compressed with: `"i32"` or `"f64"`.
#' @param n Length of the original vector.
#'
#' @returns An R `integer` vector of length `n` for `"i32"`, a `double`
#'   vector for `"f64"`.
#'
#' @export
#'
#' @examples
#' x <- c(3L, 5L, 2L, 10L, 15L)
#' comp <- pco_compress(x, dtype = "i32")
#' pco_decompress(comp, dtype = "i32", n = length(x))
pco_decompress <- function(compressed, dtype = c("i32", "f64"), n) {
  dtype <- match.arg(dtype)
  if (!is.raw(compressed)) {
    stop("compressed must be raw", call. = FALSE)
  }
  .Call("pcodec_decompress", compressed, dtype, as.integer(n))
}
