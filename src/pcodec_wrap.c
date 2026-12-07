#include <R.h>
#include <Rinternals.h>
#include <string.h>

#include "cpcodec.h"

static void check_pco(PcoError e) {
  switch (e) {
  case PcoSuccess:
    return;
  case PcoInvalidType:
    Rf_error("pco: invalid dtype");
  case PcoCompressionError:
    Rf_error("pco: compression failed");
  case PcoDecompressionError:
    Rf_error("pco: decompression failed (corrupt input?)");
  }
}

/* The POC supports exactly the two dtypes R has native vector types for:
 * i32 (integer) and f64 (double). */
static int parse_dtype(SEXP dtype, unsigned char *pco_dtype) {
  const char *name = CHAR(STRING_ELT(dtype, 0));
  if (strcmp(name, "i32") == 0) {
    *pco_dtype = PCO_TYPE_I32;
    return 1;
  }
  if (strcmp(name, "f64") == 0) {
    *pco_dtype = PCO_TYPE_F64;
    return 1;
  }
  Rf_error("pco: unsupported dtype '%s' (expected 'i32' or 'f64')", name);
}

SEXP pco_compress(SEXP x, SEXP dtype, SEXP level) {
  unsigned char pco_dtype;
  parse_dtype(dtype, &pco_dtype);

  size_t n_elem = (size_t)xlength(x);
  size_t bound = pco_standalone_guarantee_file_size(n_elem, pco_dtype);
  if (bound == 0) {
    Rf_error("pco: could not determine output size for %zu elements", n_elem);
  }

  SEXP out = PROTECT(allocVector(RAWSXP, (R_xlen_t)bound));

  PcoChunkConfig config = {(unsigned int)INTEGER(level)[0], 0};

  size_t n_written = 0;

  PcoError e = pco_standalone_simple_compress_into(DATAPTR_RO(x), n_elem, pco_dtype, &config, RAW(out), bound, &n_written);
  check_pco(e);

  if (n_written < bound) {
    Rf_xlengthgets(out, (R_xlen_t)n_written);
  }

  UNPROTECT(1);
  return out;
}

/* Decompress directly into the R vector: INTEGER and REAL match the native
 * i32/f64 layout pco writes, so no intermediate buffer or per-element
 * conversion is needed. */
SEXP pco_decompress(SEXP compressed, SEXP dtype, SEXP n) {
  unsigned char pco_dtype;
  parse_dtype(dtype, &pco_dtype);

  size_t n_elem = (size_t)INTEGER(n)[0];

  int is_int = pco_dtype == PCO_TYPE_I32;

  SEXP out = PROTECT(allocVector(is_int ? INTSXP : REALSXP, (R_xlen_t)n_elem));
  void *buf = is_int ? (void *)INTEGER(out) : (void *)REAL(out);

  size_t n_written = 0;

  PcoError e = pco_standalone_simple_decompress_into(RAW(compressed), (size_t)xlength(compressed), pco_dtype, buf, n_elem, &n_written);
  check_pco(e);

  if (n_written != n_elem) {
    Rf_error("pco: expected %zu elements, got %zu", n_elem, n_written);
  }

  UNPROTECT(1);
  return out;
}

static const R_CallMethodDef callMethods[] = {
  {"pcodec_compress", (DL_FUNC)&pco_compress, 3},
  {"pcodec_decompress", (DL_FUNC)&pco_decompress, 3},
  {NULL, NULL, 0}
};

void R_init_rpcodec(DllInfo *dll) {
  R_registerRoutines(dll, NULL, callMethods, NULL, NULL);
  R_useDynamicSymbols(dll, FALSE);
}
