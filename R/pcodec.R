#' Compress a numeric vector with pcodec
#'
#' @param x A numeric vector (`integer` or `double`), without any `NA`s
#' @param level Compression level from 0 to 12. Higher levels compress more
#'   but are slower. Default is 8.
#'
#' @returns A raw vector of the compressed bytes.
#'
#' @export
#'
#' @examples
#' comp <- pco_compress(c(3L, 5L, 2L, 10L, 15L))
#' is.raw(comp)
pco_compress <- function(x, level = 8L) {
  if (anyNA(x)) {
    stop("pcodec compression is incompatible with NAs", call. = FALSE)
  }
  if (!is.integer(level) || length(level) != 1L || level < 0L || level > 12L) {
    stop("level must be a single integer from 0 to 12", call. = FALSE)
  }
  .Call("pcodec_compress", x, level)
}

#' Decompress bytes produced by [pco_compress()]
#'
#' @param compressed A raw vector from [pco_compress()], or any standalone
#'   pco archive.
#' @param n numeric. The (maximal) number of records to be read. You can use an
#'   over-estimate here, but not too large as storage is reserved for `n` items.
#'
#' @returns An R `integer` vector of length `n` when the origin data was
#'   of int type AND fits R's 32-bit integers. Otherwise a `double` vector.
#'
#' @export
#'
#' @examples
#' x <- c(3L, 5L, 2L, 10L, 15L)
#' comp <- pco_compress(x)
#' pco_decompress(comp, n = length(x))
pco_decompress <- function(compressed, n = 1L) {
  # n is using `readBin()` convention
  if (!is.raw(compressed)) {
    stop("compressed must be raw", call. = FALSE)
  }
  .Call("pcodec_decompress", compressed, as.integer(n))
}
