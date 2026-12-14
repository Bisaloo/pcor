tf <- tempfile()
download.file(
  "https://github.com/pcodec/pcodec/archive/refs/tags/v1.1.0.tar.gz",
  tf,
  mode = "wb"
)

# Extract upstream into a temp dir, then copy out just the pieces we keep
# (the C FFI crate and the license) under src/pco_c. After this, hand-tune
# src/pco_c/Cargo.toml: replace the upstream `workspace = true` dependencies
# with standalone, exactly-pinned versions.
tdir <- tempfile("pcodec-")
untar(tf, exdir = tdir)

dir.create("src/pco_c", showWarnings = FALSE)
to_copy <- c(
  "pco_c/include",
  "pco_c/src",
  "pco_c/Cargo.toml",
  "pco_c/cbindgen.toml",
  "pco_c/README.md",
  "pco_c/run_cbindgen.sh",
  "LICENSE"
)
for (f in to_copy) {
  file.copy(
    file.path(file.path(tdir, "pcodec-1.1.0"), f),
    "src/pco_c/",
    recursive = TRUE,
    overwrite = TRUE
  )
}

unlink(tdir, recursive = TRUE)
