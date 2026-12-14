

<!-- README.md is generated from README.qmd. Please edit that file -->

# pcor

<!-- badges: start -->

[![R-CMD-check](https://github.com/Bisaloo/pcor/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/Bisaloo/pcor/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

The goal of pcor is to provide efficient roundtrip conversion of numeric
vectors to compressed raw vectors, via the ‘pcodec’ Rust crate.

## Installation

To install the stable version of this package (from CRAN, once
released), you can use:

``` r
install.packages("pcor")
```

You can also install the development version from GitHub:

``` r
if (!requireNamespace("pak", quietly = TRUE)) {
  install.packages("pak")
}
pak::pak("Bisaloo/pcor")
```

## Example

This package provides two functions:

- `pco_compress()`: conversion to compressed raw vectors
- `pco_decompress()`: decompression of compressed raw vectors

``` r
library(pcor)
x <- c(3L, 5L, 2L, 10L, 15L)
comp <- pco_compress(x)
is.raw(comp)
#> [1] TRUE
pco_decompress(comp, n = length(x))
#> [1]  3  5  2 10 15
```

`pco_compress()` and `pco_decompress()` are inverse operations for
compressing and decompressing numeric vectors.

## Interoperability

The compressed data can be written to / read from disk and then read
back from other languages wrapping the ‘pcodec’ Rust crate (Rust,
Python, Java):

``` r
p <- tempfile(fileext = ".pco")
writeBin(comp, p)
comp_from_disk <- readBin(p, what = "raw", n = length(comp))

pco_decompress(comp_from_disk, n = length(x))
#> [1]  3  5  2 10 15
```
