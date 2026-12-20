/* HW09B: Verify FPGA signatures with the pinned CROSS C reference.
 * Laboratory public artifacts only; no secret key or RNG is required.
 * Compile with CATEGORY_1, RSDPG, SPEED, NO_TREES, SKIP_ASSERT.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "CROSS.h"

#if !defined(CATEGORY_1) || !defined(RSDPG) || !defined(SPEED) || !defined(NO_TREES)
#error "HW09B requires the RSDPG-1-fast reference configuration"
#endif
#if !defined(SKIP_ASSERT)
#error "Use the same SKIP_ASSERT setting as gen_verify_reference.py"
#endif

_Static_assert(sizeof(sk_t) == 32, "unexpected secret key layout");
_Static_assert(sizeof(pk_t) == 54, "unexpected public key layout");
_Static_assert(sizeof(CROSS_sig_t) == 11980, "unexpected signature layout");

enum { MSG_BYTES = 32, PATH_CAP = 4096 };

static int read_exact(const char *dir, const char *name,
                      void *dest, size_t size)
{
    char path[PATH_CAP];
    int n = snprintf(path, sizeof path, "%s/%s", dir, name);
    if (n < 0 || (size_t)n >= sizeof path) {
        fprintf(stderr, "ERROR: artifact path too long\n");
        return 0;
    }
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "ERROR: cannot open %s\n", name);
        return 0;
    }
    size_t got = fread(dest, 1, size, f);
    int extra = fgetc(f);
    int ok = got == size && extra == EOF && !ferror(f);
    if (fclose(f) != 0) ok = 0;
    if (!ok) fprintf(stderr, "ERROR: wrong size or read failure: %s (expected %zu B)\n", name, size);
    return ok;
}

static int verify_case(const char *id, const char *label, const pk_t *pk,
                       const unsigned char msg[MSG_BYTES],
                       const CROSS_sig_t *sig, int expected)
{
    /* Binary digest: pass exactly 32 bytes, never strlen() or hex. */
    int actual = CROSS_verify(pk, (const char *)msg, MSG_BYTES, sig);
    if (actual != 0 && actual != 1) {
        fprintf(stderr, "ERROR %s unexpected CROSS_verify return=%d\n", id, actual);
        return 0;
    }
    printf("%s %s %s expected=%s actual=%s c_return=%d\n",
           actual == expected ? "PASS" : "FAIL", id, label,
           expected ? "VALID" : "INVALID", actual ? "VALID" : "INVALID", actual);
    return actual == expected;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s ARTIFACT_DIRECTORY\n", argv[0]);
        return 1;
    }
    pk_t pk;
    CROSS_sig_t text_sig, image_sig;
    unsigned char text[MSG_BYTES], text_mod[MSG_BYTES];
    unsigned char image[MSG_BYTES], image_mod[MSG_BYTES];
    const char *dir = argv[1];

    /* Load every input before calling the reference; exact lengths only. */
    if (!read_exact(dir, "public_key.bin", &pk, sizeof pk) ||
        !read_exact(dir, "text_fpga_signature.bin", &text_sig, sizeof text_sig) ||
        !read_exact(dir, "image_fpga_signature.bin", &image_sig, sizeof image_sig) ||
        !read_exact(dir, "text_digest.bin", text, sizeof text) ||
        !read_exact(dir, "text_modified_digest.bin", text_mod, sizeof text_mod) ||
        !read_exact(dir, "image_digest.bin", image, sizeof image) ||
        !read_exact(dir, "image_modified_digest.bin", image_mod, sizeof image_mod)) {
        puts("FAIL HW09B INPUT VALIDATION");
        return 1;
    }
    if (memcmp(text, text_mod, MSG_BYTES) == 0 ||
        memcmp(image, image_mod, MSG_BYTES) == 0) {
        puts("FAIL HW09B IDENTICAL ORIGINAL AND MUTATED DIGEST");
        return 1;
    }
    printf("Profile: RSDPG-1-fast | SK=%zu PK=%zu SIG=%zu MSG=%d\n",
           sizeof(sk_t), sizeof(pk_t), sizeof(CROSS_sig_t), MSG_BYTES);
    puts("Scope: FPGA-generated raw signatures; independent C verification");
    int passed = 0;
    passed += verify_case("C01", "original text", &pk, text, &text_sig, 1);
    passed += verify_case("C02", "modified text", &pk, text_mod, &text_sig, 0);
    passed += verify_case("C03", "original image", &pk, image, &image_sig, 1);
    passed += verify_case("C04", "modified image", &pk, image_mod, &image_sig, 0);
    printf("%s HW09B FPGA TO C %d/4\n", passed == 4 ? "PASS" : "FAIL", passed);
    return passed == 4 ? 0 : 1;
}
