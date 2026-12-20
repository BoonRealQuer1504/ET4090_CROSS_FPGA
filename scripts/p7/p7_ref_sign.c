/* HW09C: Sign the two P7 binary digests using the pinned CROSS C reference.
 * Windows CSPRNG only. The existing laboratory secret key is read in place;
 * only raw public signatures are exported. No FPGA or Mock calls here.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <limits.h>
#include <windows.h>
#include <bcrypt.h>
#include "CROSS.h"
#include "csprng_hash.h"

#if !defined(CATEGORY_1) || !defined(RSDPG) || !defined(SPEED) || !defined(NO_TREES) || !defined(SKIP_ASSERT)
#error "Use the same RSDPG-1-fast configuration as HW09B"
#endif
_Static_assert(sizeof(sk_t) == 32, "unexpected secret key layout");
_Static_assert(sizeof(pk_t) == 54, "unexpected public key layout");
_Static_assert(sizeof(CROSS_sig_t) == 11980, "unexpected signature layout");

enum { MSG_BYTES = 32, PATH_CAP = 4096 };
static int rng_allowed;
static unsigned long long rng_calls, rng_bytes;

/* Exact prototype from the pinned csprng_hash.h; fail closed. */
void randombytes(unsigned char *x, unsigned long long xlen)
{
    if (!rng_allowed || (!x && xlen) || xlen > ULLONG_MAX - rng_bytes) {
        fputs("FAIL: unexpected RNG request\n", stderr);
        exit(90);
    }
    ++rng_calls;
    rng_bytes += xlen;
    while (xlen) {
        ULONG n = xlen > ULONG_MAX ? ULONG_MAX : (ULONG)xlen;
        if (BCryptGenRandom(NULL, x, n, BCRYPT_USE_SYSTEM_PREFERRED_RNG) != 0) {
            fputs("FAIL: Windows CSPRNG failed\n", stderr);
            exit(91);
        }
        x += n;
        xlen -= n;
    }
}

static int join(char *path, const char *dir, const char *name)
{
    int n = snprintf(path, PATH_CAP, "%s/%s", dir, name);
    return n >= 0 && (size_t)n < PATH_CAP;
}

static int read_exact(const char *path, void *dest, size_t size)
{
    FILE *f = fopen(path, "rb");
    if (!f) return 0;
    size_t got = fread(dest, 1, size, f);
    int extra = fgetc(f);
    int ok = got == size && extra == EOF && !ferror(f);
    if (fclose(f) != 0) ok = 0;
    return ok;
}

static int read_artifact(const char *dir, const char *name, void *dest, size_t size)
{
    char path[PATH_CAP];
    if (!join(path, dir, name) || !read_exact(path, dest, size)) {
        fprintf(stderr, "FAIL: invalid input %s (expected %zu B)\n", name, size);
        return 0;
    }
    return 1;
}

static int write_new(const char *dir, const char *name, const CROSS_sig_t *sig)
{
    char path[PATH_CAP];
    if (!join(path, dir, name)) return 0;
    /* C11 exclusive creation: never overwrite a previous artifact. */
    FILE *f = fopen(path, "wbx");
    if (!f) return 0;
    int ok = fwrite(sig, 1, sizeof *sig, f) == sizeof *sig;
    if (fclose(f) != 0) ok = 0;
    if (!ok) (void)remove(path);
    return ok;
}

static int sign_checked(const sk_t *sk, const pk_t *pk,
                        const unsigned char *msg, const unsigned char *mod,
                        CROSS_sig_t *sig, const char *label)
{
    unsigned long long before = rng_bytes, calls = rng_calls;
    rng_allowed = 1;
    CROSS_sign(sk, (const char *)msg, MSG_BYTES, sig);
    rng_allowed = 0;
    if (rng_bytes == before || rng_calls == calls) {
        fprintf(stderr, "FAIL: %s signing did not request randomness\n", label);
        return 0;
    }
    int valid = CROSS_verify(pk, (const char *)msg, MSG_BYTES, sig);
    int invalid = CROSS_verify(pk, (const char *)mod, MSG_BYTES, sig);
    printf("%s C SIGN %s | self_valid=%d modified_valid=%d | rng_calls=%llu rng_bytes=%llu\n",
           valid == 1 && invalid == 0 ? "PASS" : "FAIL", label,
           valid, invalid, rng_calls - calls, rng_bytes - before);
    return valid == 1 && invalid == 0;
}

int main(int argc, char **argv)
{
    if (argc != 4) {
        fputs("Usage: p7_ref_sign SECRET_KEY_FILE ARTIFACT_DIR NEW_OUTPUT_DIR\n", stderr);
        return 1;
    }
    sk_t sk = {0};
    pk_t pk;
    CROSS_sig_t text_sig = {0}, image_sig = {0};
    unsigned char text[MSG_BYTES], text_mod[MSG_BYTES], image[MSG_BYTES], image_mod[MSG_BYTES];
    int ok = 0;
    if (!read_artifact(argv[2], "public_key.bin", &pk, sizeof pk) ||
        !read_artifact(argv[2], "text_digest.bin", text, sizeof text) ||
        !read_artifact(argv[2], "text_modified_digest.bin", text_mod, sizeof text_mod) ||
        !read_artifact(argv[2], "image_digest.bin", image, sizeof image) ||
        !read_artifact(argv[2], "image_modified_digest.bin", image_mod, sizeof image_mod)) goto cleanup;
    if (memcmp(text, text_mod, MSG_BYTES) == 0 || memcmp(image, image_mod, MSG_BYTES) == 0) goto cleanup;
    if (!read_exact(argv[1], &sk, sizeof sk)) {
        fputs("FAIL: cannot read existing 32-byte laboratory secret key\n", stderr);
        goto cleanup;
    }
    puts("Profile: RSDPG-1-fast | SK=32 PK=54 SIG=11980 MSG=32");
    puts("RNG: Windows BCryptGenRandom | raw signatures only | no FPGA");
    if (!sign_checked(&sk, &pk, text, text_mod, &text_sig, "text") ||
        !sign_checked(&sk, &pk, image, image_mod, &image_sig, "image")) goto cleanup;
    SecureZeroMemory(&sk, sizeof sk);
    if (!write_new(argv[3], "text_c_signature.bin", &text_sig) ||
        !write_new(argv[3], "image_c_signature.bin", &image_sig)) {
        fputs("FAIL: signature output (use a fresh output directory for a retry)\n", stderr);
        goto cleanup;
    }
    puts("PASS HW09C C SIGN 2/2 (C SELF-CHECKS; FPGA VERIFY PENDING)");
    ok = 1;
cleanup:
    SecureZeroMemory(&sk, sizeof sk);
    if (!ok) puts("FAIL HW09C C SIGN");
    return ok ? 0 : 1;
}
