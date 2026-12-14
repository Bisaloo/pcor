# Decompress bytes produced by [`pco_compress()`](https://hugogruson.fr/pcor/reference/pco_compress.md)

Decompress bytes produced by
[`pco_compress()`](https://hugogruson.fr/pcor/reference/pco_compress.md)

## Usage

``` r
pco_decompress(compressed, n = 1L)
```

## Arguments

- compressed:

  A raw vector from
  [`pco_compress()`](https://hugogruson.fr/pcor/reference/pco_compress.md),
  or any standalone pco archive.

- n:

  numeric. The (maximal) number of records to be read. You can use an
  over-estimate here, but not too large as storage is reserved for `n`
  items.

## Value

An R `integer` vector of length `n` when the origin data was of int type
AND fits R's 32-bit integers. Otherwise a `double` vector.

## Examples

``` r
x <- c(3L, 5L, 2L, 10L, 15L)
comp <- pco_compress(x)
pco_decompress(comp, n = length(x))
#> [1]  3  5  2 10 15
```
