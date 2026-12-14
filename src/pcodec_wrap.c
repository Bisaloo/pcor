#include <R.h>
#include <Rinternals.h>
#include <stdint.h>

#include "cpcodec.h"

/* pcordec's own archive inspection (not part of the vendored pcodec);
 * see pco_peek.c, compiled alongside this file. */
unsigned char pco_peek_dtype(const uint8_t *compressed, size_t len);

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

/* ------------------------------------------------------------------ *
 * dtype table
 *
 * Compression is limited to the two dtypes R has native vector types
 * for (i32/integer, f64/double) -- see pco_compress. Decompression
 * supports every pco dtype except f16; the dtype is auto-detected from
 * the archive (the file stores it -- see pco_decompress). For the
 * non-native dtypes the data must be converted from a temporary buffer
 * with the dtype's native layout (see the decode helpers below).
 * ------------------------------------------------------------------ */

#define DT_INT 0
#define DT_FLOAT 1

typedef struct {
  unsigned char pco_dtype;
  size_t elsize;
  int kind;
} dtype_info;

/* One entry per supported pco type code (f16 omitted: no R-side path). */
static const dtype_info dtypes[] = {
  {PCO_TYPE_I32, 4, DT_INT},
  {PCO_TYPE_F64, 8, DT_FLOAT},
  {PCO_TYPE_U8, 1, DT_INT},
  {PCO_TYPE_I8, 1, DT_INT},
  {PCO_TYPE_U16, 2, DT_INT},
  {PCO_TYPE_I16, 2, DT_INT},
  {PCO_TYPE_U32, 4, DT_INT},
  {PCO_TYPE_F32, 4, DT_FLOAT},
  {PCO_TYPE_U64, 8, DT_INT},
  {PCO_TYPE_I64, 8, DT_INT},
};

static const int n_dtypes = (int)(sizeof(dtypes) / sizeof(dtypes[0]));

/* Map a pco type code (as stored in the archive) to its table entry.
 * f16 (PCO_TYPE_F16) has no R-side path, so it is intentionally absent. */
static const dtype_info *dtype_from_code(unsigned char code) {
  for (int i = 0; i < n_dtypes; ++i) {
    if (dtypes[i].pco_dtype == code) {
      return &dtypes[i];
    }
  }
  Rf_error("pco: the archive's dtype is not supported");
}

/* ------------------------------------------------------------------ *
 * Decoding: pco writes into a native-layout buffer; for i32 and f64
 * that buffer IS the returned R vector. For every other dtype it is a
 * temporary buffer, converted element by element: integral dtypes come
 * back as R `integer` when every value fits, otherwise as `double`.
 * ------------------------------------------------------------------ */

static double decode_elem(const void *buf, size_t i, unsigned char pco_dtype) {
  switch (pco_dtype) {
  case PCO_TYPE_U8:
    return (double)((const uint8_t *)buf)[i];
  case PCO_TYPE_I8:
    return (double)((const int8_t *)buf)[i];
  case PCO_TYPE_U16:
    return (double)((const uint16_t *)buf)[i];
  case PCO_TYPE_I16:
    return (double)((const int16_t *)buf)[i];
  case PCO_TYPE_U32:
    return (double)((const uint32_t *)buf)[i];
  case PCO_TYPE_I64:
    return (double)((const int64_t *)buf)[i];
  case PCO_TYPE_U64:
    return (double)((const uint64_t *)buf)[i]; /* correctly rounded */
  case PCO_TYPE_F32:
    return (double)((const float *)buf)[i];
  default:
    Rf_error("pco: internal error, unhandled dtype %u", pco_dtype);
  }
}

/* Whether the values in the native-layout buffer all fit an R integer.
 * Only called for integral dtypes (floats always decode to double). */
static int fits_int32(const void *buf, size_t n, unsigned char pco_dtype) {
  switch (pco_dtype) {
  case PCO_TYPE_I8:
  case PCO_TYPE_U8:
  case PCO_TYPE_I16:
  case PCO_TYPE_U16:
    return 1; /* always within INT range */
  case PCO_TYPE_U32: {
    const uint32_t *b = buf;
    for (size_t i = 0; i < n; ++i) {
      if ((int64_t)b[i] > INT_MAX) {
        return 0;
      }
    }
    return 1;
  }
  case PCO_TYPE_I64: {
    const int64_t *b = buf;
    for (size_t i = 0; i < n; ++i) {
      if (b[i] < INT_MIN || b[i] > INT_MAX) {
        return 0;
      }
    }
    return 1;
  }
  case PCO_TYPE_U64: {
    const uint64_t *b = buf;
    for (size_t i = 0; i < n; ++i) {
      if (b[i] > (uint64_t)INT_MAX) {
        return 0;
      }
    }
    return 1;
  }
  default:
    return 0;
  }
}

/* Convert the native-layout buffer into a freshly allocated R vector:
 * R `integer` when every value fits in 32 bits (floats become
 * `double`), otherwise `double`. */
static SEXP convert(const void *buf, size_t n, const dtype_info *di) {
  int as_int = di->kind != DT_FLOAT && fits_int32(buf, n, di->pco_dtype);
  SEXP out = PROTECT(allocVector(as_int ? INTSXP : REALSXP, (R_xlen_t)n));
  if (as_int) {
    int *dst = INTEGER(out);
    for (size_t i = 0; i < n; ++i) {
      dst[i] = (int)decode_elem(buf, i, di->pco_dtype);
    }
  } else {
    double *dst = REAL(out);
    for (size_t i = 0; i < n; ++i) {
      dst[i] = decode_elem(buf, i, di->pco_dtype);
    }
  }
  UNPROTECT(1);
  return out;
}

SEXP pco_compress(SEXP x, SEXP level) {
  unsigned char pco_dtype;
  switch (TYPEOF(x)) {
  case INTSXP:
    pco_dtype = PCO_TYPE_I32;
    break;
  case REALSXP:
    pco_dtype = PCO_TYPE_F64;
    break;
  default:
    Rf_error("pco: unsupported R type");
  }

  size_t n_elem = (size_t)xlength(x);
  size_t bound = pco_standalone_guarantee_file_size(n_elem, pco_dtype);
  if (bound == 0) {
    Rf_error("pco: could not determine output size for %zu elements", n_elem);
  }

  SEXP out = PROTECT(allocVector(RAWSXP, (R_xlen_t)bound));

  // Config has two elements:
  // - level
  // - max number of elements per page (0 lets pcodec decide)
  PcoChunkConfig config = {(unsigned int)INTEGER(level)[0], 0};

  size_t n_written = 0;

  PcoError e = pco_standalone_simple_compress_into(DATAPTR_RO(x), n_elem, pco_dtype, &config, RAW(out), bound, &n_written);
  check_pco(e);

  if (n_written < bound) {
    out = Rf_xlengthgets(out, (R_xlen_t)n_written);
  }

  UNPROTECT(1);
  return out;
}

SEXP pco_decompress(SEXP compressed, SEXP n) {
  size_t n_elem = (size_t)INTEGER(n)[0];
  if (n_elem == 0) {
    return R_NilValue; /* empty archive: dtype is irrelevant */
  }

  unsigned char code = pco_peek_dtype(RAW(compressed), (size_t)xlength(compressed));
  if (code == 0) {
    Rf_error("pco: not a valid pco archive (corrupt input?)");
  }
  const dtype_info *di = dtype_from_code(code);

  /* For i32/f64 the R vector matches pco's layout, so decompress
   * straight into it; everything else goes through a temp buffer. */
  int native = di->pco_dtype == PCO_TYPE_I32 || di->pco_dtype == PCO_TYPE_F64;
  SEXP out = NULL;
  void *buf;
  int n_protect = 0;
  if (native) {
    out = PROTECT(allocVector(di->kind == DT_INT ? INTSXP : REALSXP, (R_xlen_t)n_elem));
    n_protect = 1;
    if (di->kind == DT_INT) {
      buf = (void *)INTEGER(out);
    } else {
      buf = (void *)REAL(out);
    }
  } else {
    buf = R_alloc(n_elem * di->elsize, 1);
  }

  size_t n_written = 0;

  PcoError e = pco_standalone_simple_decompress_into(RAW(compressed), (size_t)xlength(compressed), di->pco_dtype, buf, n_elem, &n_written);
  check_pco(e);

  if (n_written < n_elem) {
    n_elem = n_written;
  }

  if (!native) {
    out = convert(buf, n_elem, di);
    PROTECT(out);
    n_protect++;
  }
  out = Rf_xlengthgets(out, (R_xlen_t)n_elem);

  UNPROTECT(n_protect);
  return out;
}

static const R_CallMethodDef callMethods[] = {
  {"pcodec_compress", (DL_FUNC)&pco_compress, 2},
  {"pcodec_decompress", (DL_FUNC)&pco_decompress, 2},
  {NULL, NULL, 0}
};

void R_init_pcor(DllInfo *dll) {
  R_registerRoutines(dll, NULL, callMethods, NULL, NULL);
  R_useDynamicSymbols(dll, FALSE);
}
