#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "parameters.h"
#include "csprng_hash.h"

#if defined(BITS_M_FZ_CT_RNG)
    #define ZLEN M
    #define ZBUDGET BITS_M_FZ_CT_RNG
    #define SAMPLE_Z csprng_fz_inf_w
#elif defined(BITS_N_FZ_CT_RNG)
    #define ZLEN N
    #define ZBUDGET BITS_N_FZ_CT_RNG
    #define SAMPLE_Z csprng_fz_vec
#else
    #error Unsupported CROSS parameter set
#endif

#define META(name, value) \
    printf("%s=%u\n", name, (unsigned)(value))

#define PRINT_VECTOR(name, vector) do { \
    printf("%s=", name); \
    for (size_t i = 0; \
         i < sizeof(vector)/sizeof((vector)[0]); i++) { \
        printf("%s%u", i ? "," : "", \
               (unsigned)(vector)[i]); \
    } \
    printf("\n"); \
} while (0)

static void print_hex(const char *name,
                      const uint8_t *data,
                      size_t length)
{
    printf("%s=", name);

    for (size_t i = 0; i < length; i++)
        printf("%02x", (unsigned)data[i]);

    printf("\n");
}

int main(int argc, char **argv)
{
    unsigned case_id = argc > 1 ? atoi(argv[1]) : 0;

    uint8_t seed[32];
    uint8_t digest[HASH_DIGEST_LENGTH];

    uint8_t raw_a[32];
    uint8_t raw_b[32];
    uint8_t tail[16];

    FZ_ELEM fz[ZLEN];
    FP_ELEM fp[N];
    FP_ELEM chall1[T];
    uint8_t chall2[T];

    CSPRNG_STATE_T state_a;
    CSPRNG_STATE_T state_b;
    CSPRNG_STATE_T state_pair;
    CSPRNG_STATE_T state_chall1;

    for (size_t i = 0; i < sizeof(seed); i++)
        seed[i] = (uint8_t)(i + 73 * case_id);

    for (size_t i = 0; i < sizeof(digest); i++)
        digest[i] = (uint8_t)(0xA0 + i + 37 * case_id);

    /* Test domain separation */
    csprng_initialize(&state_a, seed,
                      sizeof(seed), 0x1234);

    csprng_randombytes(raw_a, sizeof(raw_a), &state_a);

    csprng_initialize(&state_b, seed,
                      sizeof(seed), 0x1235);

    csprng_randombytes(raw_b, sizeof(raw_b), &state_b);

    /* Test consecutive Fz and Fp sampling */
    csprng_initialize(&state_pair, seed,
                      sizeof(seed), 0x1234);

    SAMPLE_Z(fz, &state_pair);
    csprng_fp_vec(fp, &state_pair);

    csprng_randombytes(tail, sizeof(tail), &state_pair);

    /* Challenge 1 */
    csprng_initialize(&state_chall1, digest,
                      sizeof(digest),
                      CSPRNG_DOMAIN_SEP_CONST + 3*T - 1);

    csprng_fp_vec_chall_1(chall1, &state_chall1);

    /* Challenge 2 */
    expand_digest_to_fixed_weight(chall2, digest);

    puts("CROSS_REF_PROBE_V1");

    META("case", case_id);
    META("p", P);
    META("z", Z);
    META("n", N);
    META("t", T);
    META("w", W);
    META("zlen", ZLEN);

    META("hash_bytes", HASH_DIGEST_LENGTH);

    META("fp_bits", BITS_N_FP_CT_RNG);
    META("fz_bits", ZBUDGET);
    META("chall1_bits", BITS_CHALL_1_FPSTAR_CT_RNG);
    META("chall2_bits", BITS_CWSTR_RNG);

    print_hex("seed", seed, sizeof(seed));
    print_hex("digest", digest, sizeof(digest));

    print_hex("raw_a", raw_a, sizeof(raw_a));
    print_hex("raw_b", raw_b, sizeof(raw_b));

    PRINT_VECTOR("fz", fz);
    PRINT_VECTOR("fp", fp);

    print_hex("tail", tail, sizeof(tail));

    PRINT_VECTOR("chall1", chall1);
    PRINT_VECTOR("chall2", chall2);

    return 0;
}
