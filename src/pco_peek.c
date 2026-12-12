/* Read the dtype stored in a pco standalone archive: byte 5 of the
 * header ("pco!" magic, standalone version, uniform type byte).
 * Returns 0 if the input is shorter than the header; the full archive
 * is still validated by the decompressor, which runs unconditionally.
 *
 * Files written before pco 0.4.5 (no uniform type byte) are not
 * supported; every archive produced by this package or a current
 * pcodec release carries it.
 */
#include <stddef.h>
#include <stdint.h>

// TODO: Eventually open an issue to request this being included in pco_c
unsigned char pco_peek_dtype(const uint8_t *src, size_t len) {
  return len < 6 ? 0 : src[5];
}
