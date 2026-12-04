tf <- tempfile()
download.file(
  "https://github.com/pcodec/pcodec/archive/refs/tags/v1.1.0.tar.gz",
  tf,
  mode = "wb"
)
untar(
  tf,
  files = file.path(
    "pcodec-1.1.0",
    c(
      "better_io",
      "dtype_dispatch",
      "pco/src",
      "pco/build.rs",
      "pco/Cargo.toml",
      "pco/public-api.txt",
      "pco/README.md",
      "pco_c/include",
      "pco_c/src",
      "pco_c/Cargo.toml",
      "pco_c/cbindgen.toml",
      "pco_c/README.md",
      "pco_c/run_cbindgen.sh",
      "Cargo.toml",
      "LICENSE"
    )
  ),
  exdir = "src"
)
