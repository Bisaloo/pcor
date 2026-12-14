# Compress a numeric vector with pcodec

Compress a numeric vector with pcodec

## Usage

``` r
pco_compress(x, level = 8L)
```

## Arguments

- x:

  A numeric vector (`integer` or `double`), without any `NA`s

- level:

  Compression level from 0 to 12. Higher levels compress more but are
  slower. Default is 8.

## Value

A raw vector of the compressed bytes.

## Examples

``` r
comp <- pco_compress(c(3L, 5L, 2L, 10L, 15L))
is.raw(comp)
#> [1] TRUE
```
