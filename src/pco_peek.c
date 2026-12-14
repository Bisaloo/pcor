/* Read the number type byte of a standalone pco archive: the uniform type
 * from the header when present, otherwise the first chunk's type. Returns 0
 * if the input is not a standalone archive, is too short to be one, or has
 * no chunks; the full archive is still validated by the decompressor, which
 * runs unconditionally.
 *
 * Layout (standalone format, see
 * https://github.com/pcodec/pcodec/blob/main/docs/format.md):
 *
 *   [32 bits] magic "pco!"
 *   [8 bits]  standalone version
 *   [8 bits]  (version >= 3) uniform number type; 0 if none
 *   [varint]  (version >= 2) n_hint: 6 bits for the power minus 1, then
 *             `power` bits of value, 0-padded to a byte boundary
 *   [16 bits] wrapped header (major, minor format version)
 *   [8 bits]  first chunk's number type (0 = no chunks)
 *
 * Standalone versions 0 and 1 have neither the uniform type byte nor the
 * n_hint; their wrapped header follows the magic directly.
 *
 * TODO: Eventually open an issue to request this being included in pco_c.
 */
#include <stddef.h>
#include <stdint.h>

unsigned char pco_peek_dtype(const uint8_t *src, size_t len) {
  if (len < 5 || src[0] != 'p' || src[1] != 'c' || src[2] != 'o' || src[3] != '!') {
    return 0;
  }
  const unsigned char version = src[4];

  size_t offset;
  if (version >= 3) {
    if (len < 6) {
      return 0;
    }
    if (src[5] != 0) {
      return src[5];
    }
    offset = 6;
  } else if (version == 2) {
    offset = 5;
  } else if (version <= 1) {
    return len < 7 ? 0 : src[6];
  } else {
    return 0; // unknown standalone version
  }

  const unsigned int power = (src[offset] & 0x3Fu) + 1u;
  offset += (6u + power + 7u) / 8u; // varint, padded to byte boundary
  offset += 2; // wrapped header

  return offset >= len ? 0 : src[offset];
}
