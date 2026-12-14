# Getting started with the pcor package

The pcor package wraps the ‘pcodec’ Rust crate for efficient compression
and decompression of numeric vectors.

``` r

library(pcor)
```

## Efficient Compression and Decompression

Let’s jump right into an example to see how efficient it is before
explaining how it is so efficient.

For this, we generate a large numeric vector of random integers, with
some repeated values.

``` r

set.seed(20261212)
a <- sample(1:1000, 1e6, replace = TRUE)
```

The base R approach to compress this vector would be to first convert it
to a raw vector using
[`writeBin()`](https://rdrr.io/r/base/readBin.html) and then compress it
using [`memCompress()`](https://rdrr.io/r/base/memCompress.html):

``` r

z <- memCompress(writeBin(a, raw()), "zstd")
is.raw(z)
#> [1] TRUE
head(z)
#> [1] 28 b5 2f fd 80 58
```

With the rpco package, the compression is done using the
[`pco_compress()`](https://hugogruson.fr/pcor/reference/pco_compress.md)
function, directly on the numeric vector, without the need to first
convert it to a raw vector:

``` r

p <- pco_compress(a)
is.raw(p)
#> [1] TRUE
head(p)
#> [1] 70 63 6f 21 03 03
```

We can already observe one aspect of pcodec efficiency: the size of the
compressed object is smaller compared to the base R approach. This
indicates that pcodec can achieve better compression ratios for numeric
vectors.

``` r

length(z)
#> [1] 1719577
length(p)
#> [1] 1250065
length(p) < length(z)
#> [1] TRUE
```

In both cases, the compressed object is smaller than the original
numeric vector, highlighting the effectiveness of compression:

- zstd compression ratio: 1.719577
- pcodec compression ratio: 1.250065

The original numeric vector can be recovered in both cases since zstd
and pcodec are both lossless compression algorithms.

``` r

identical(readBin(memDecompress(z), "integer", n = length(a)), a)
#> [1] TRUE
identical(pco_decompress(p, n = length(a)), a)
#> [1] TRUE
```

One other aspect of efficiency is the speed of compression and
decompression, which we can benchmark using the `bench` package.

``` r

bench::mark(
  pco = pco_decompress(pco_compress(a), n = length(a)),
  mem = readBin(
    memDecompress(memCompress(writeBin(a, raw()), "zstd")),
    "integer",
    n = length(a)
  ),
  iterations = 100L
)
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 pco          17.2ms   17.5ms      55.9    8.82MB     26.3
#> 2 mem          34.1ms   35.4ms      27.7   20.73MB     93.5
```

We see that pcodec is generally faster than the base R approach using
zstd compression for a roundtrip of compression and decompression.

Overall, on this example, we observe that pcodec is both more
space-efficient and faster for compression and decompression of numeric
vectors compared to the base R approach using zstd compression.

> **Customizing the Compression Level**
>
> Both [`memCompress()`](https://rdrr.io/r/base/memCompress.html) and
> [`pco_compress()`](https://hugogruson.fr/pcor/reference/pco_compress.md)
> allow for customizing the compression level, via the `level` argument.
> Lower values typically result in faster compression with larger
> output, while higher values result in slower compression with smaller
> output.

## How Does ‘pcodec’ Work?

But how does pcodec perform so well, when zstd is often considered one
of the most efficient general-purpose compression algorithms?

The answer is visisble from the code above:

- pcodec encodes directly the numeric data (no need to
  [`as.raw()`](https://rdrr.io/r/base/raw.html) or
  [`writeBin()`](https://rdrr.io/r/base/readBin.html))
- zstd requires converting the numeric data to raw bytes first (via
  [`writeBin()`](https://rdrr.io/r/base/readBin.html))

So it appears that zstd is more flexible and can be used in more context
(e.g., strings), while pcodec is highly specialized and fully leverages
the structure of numeric data for efficient compression.

## Saving to Disk and Interoperability

Both zstd and pcodec compressed objects can be saved to disk and later
read back into R. This allows for efficient storage and sharing of
numeric data.

``` r

z_path <- tempfile(fileext = ".zstd")
p_path <- tempfile(fileext = ".pco")

writeBin(z, z_path)
writeBin(p, p_path)

z_disk <- readBin(z_path, "raw", n = file.info(z_path)$size)
p_disk <- readBin(p_path, "raw", n = file.info(p_path)$size)

identical(readBin(memDecompress(z_disk), "integer", n = length(a)), a)
#> [1] TRUE
identical(pco_decompress(p_disk, n = length(a)), a)
#> [1] TRUE
```

These `.zstd` and `.pco` files can be read back into R, as shown above,
or read in other programming environments that support zstd and pcodec
compression, respectively.

## Session info

``` r

sessionInfo()
#> R version 4.6.2 (2026-10-29)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 26.04.1 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0
#> 
#> locale:
#>  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
#>  [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
#>  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
#> [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
#> 
#> time zone: UTC
#> tzcode source: system (glibc)
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] pcor_0.0.0.9000
#> 
#> loaded via a namespace (and not attached):
#>  [1] digest_0.6.39   utf8_1.2.6      fastmap_1.2.0   xfun_0.63      
#>  [5] magrittr_2.0.5  glue_1.8.1      tibble_3.3.1    knitr_1.52     
#>  [9] pkgconfig_2.0.3 htmltools_0.5.9 rmarkdown_2.32  lifecycle_1.0.5
#> [13] profmem_0.7.0   cli_3.6.6       bench_1.1.4     vctrs_0.7.4    
#> [17] compiler_4.6.2  tools_4.6.2     evaluate_1.0.5  pillar_1.11.1  
#> [21] yaml_2.3.12     otel_0.3.0      rlang_1.3.0     jsonlite_2.0.0
```
