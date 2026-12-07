#include "cross_sign_probe_layout.h"
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stddef.h>

#include "api.h"
#include "CROSS.h"
#include "csprng_hash.h"

#define RNG_CAPACITY 4096
#define MESSAGE_CAPACITY 1024

static unsigned char rng_buffer[RNG_CAPACITY];
static size_t rng_position = 0;
static unsigned int rng_calls = 0;
static const char *rng_phase = "none";

static void fail(const char *reason)
{
    fprintf(stderr, "FAIL: %s\n", reason);
    exit(EXIT_FAILURE);
}

static void emit_hex(
    const char *name,
    const unsigned char *data,
    size_t length
)
{
    printf("%s=", name);

    for (size_t i = 0; i < length; ++i) {
        printf("%02x", (unsigned int)data[i]);
    }

    printf("\n");
}

static void read_hex(
    unsigned char *data,
    size_t length
)
{
    unsigned int value;

    for (size_t i = 0; i < length; ++i) {
        if (scanf("%2x", &value) != 1) {
            fail("invalid hexadecimal input");
        }

        data[i] = (unsigned char)value;
    }
}

static void set_rng(
    const char *phase,
    const unsigned char *data
)
{
    memcpy(rng_buffer, data, RNG_CAPACITY);

    rng_position = 0;
    rng_calls = 0;
    rng_phase = phase;
}

/* Deterministic RNG for verification only. */

void randombytes(
    unsigned char *x,
    unsigned long long n
)
{
    if (n > RNG_CAPACITY - rng_position) {
        fail("deterministic RNG exhausted");
    }

    memcpy(
        x,
        rng_buffer + rng_position,
        (size_t)n
    );

    printf(
        "rng.%s.%u=%zu,%llu\n",
        rng_phase,
        rng_calls,
        rng_position,
        n
    );

    rng_position += (size_t)n;
    rng_calls++;
}

static void emit_signature_fields(
    const unsigned char *signature
)
{
    CROSS_sig_t sig;

    if (sizeof(sig) != CRYPTO_BYTES) {
        fail("CROSS_sig_t size mismatch");
    }

    memcpy(&sig, signature, sizeof(sig));

#define FIELD(name) do {                           \
    printf("layout.%s=%zu,%zu\n",                   \
        #name,                                     \
        offsetof(CROSS_sig_t, name),               \
        sizeof(sig.name));                         \
    emit_hex("field." #name,                        \
        (const unsigned char *)&sig.name,          \
        sizeof(sig.name));                         \
} while (0)

#include "sign_fields.inc"

#undef FIELD
}

int main(void)
{
    unsigned char key_rng[RNG_CAPACITY];
    unsigned char sign_rng[RNG_CAPACITY];

    unsigned char message[MESSAGE_CAPACITY];

    unsigned char sk[CRYPTO_SECRETKEYBYTES];
    unsigned char pk[CRYPTO_PUBLICKEYBYTES];

    unsigned long long message_len;
    unsigned long long sm_len = 0;
    unsigned long long recovered_len = 0;

    unsigned char *sm;
    unsigned char *recovered;

    if (scanf("%llu", &message_len) != 1) {
        fail("missing message length");
    }

    if (message_len == 0 ||
        message_len > MESSAGE_CAPACITY) {
        fail("unsupported test message length");
    }

    read_hex(key_rng, RNG_CAPACITY);
    read_hex(sign_rng, RNG_CAPACITY);
    read_hex(message, (size_t)message_len);

    sm = malloc(CRYPTO_BYTES + MESSAGE_CAPACITY);
    recovered = malloc(
        CRYPTO_BYTES + MESSAGE_CAPACITY
    );

    if (sm == NULL || recovered == NULL) {
        fail("memory allocation");
    }

    memset(sk, 0, sizeof(sk));
    memset(pk, 0, sizeof(pk));

    memset(
        sm,
        0,
        CRYPTO_BYTES + MESSAGE_CAPACITY
    );

    /* Phase 1: Key generation */

    set_rng("keygen", key_rng);

    if (crypto_sign_keypair(pk, sk) != 0) {
        fail("crypto_sign_keypair");
    }

    printf("keygen_rng_used=%zu\n", rng_position);
    printf("keygen_rng_calls=%u\n", rng_calls);

    /* Phase 2: Signature generation */

    set_rng("sign", sign_rng);

    if (crypto_sign(
            sm,
            &sm_len,
            message,
            message_len,
            sk
        ) != 0) {
        fail("crypto_sign");
    }

    printf("sign_rng_used=%zu\n", rng_position);
    printf("sign_rng_calls=%u\n", rng_calls);

    if (sm_len != CRYPTO_BYTES + message_len) {
        fail("signed message length");
    }

    if (memcmp(
            sm + CRYPTO_BYTES,
            message,
            (size_t)message_len
        ) != 0) {
        fail("signed message layout");
    }

    /* Phase 3: Valid signature verification */

    if (crypto_sign_open(
            recovered,
            &recovered_len,
            sm,
            sm_len,
            pk
        ) != 0) {
        fail("valid signature rejected");
    }

    if (recovered_len != message_len ||
        memcmp(
            recovered,
            message,
            (size_t)message_len
        ) != 0) {
        fail("recovered message mismatch");
    }

    printf("verify_valid=1\n");

    /* Phase 4: Modified message verification */

    sm[CRYPTO_BYTES] ^= 1;

    if (crypto_sign_open(
            recovered,
            &recovered_len,
            sm,
            sm_len,
            pk
        ) == 0) {
        fail("modified message accepted");
    }

    sm[CRYPTO_BYTES] ^= 1;

    printf("verify_modified=0\n");

    /* Phase 5: Export reference data */

    printf("sk_bytes=%zu\n", sizeof(sk));
    printf("pk_bytes=%zu\n", sizeof(pk));
    printf("sig_bytes=%zu\n", (size_t)CRYPTO_BYTES);

    emit_hex("sk", sk, sizeof(sk));
    emit_hex("pk", pk, sizeof(pk));

    emit_hex(
        "signature",
        sm,
        (size_t)CRYPTO_BYTES
    );

    emit_signature_fields(sm);

    printf("result=PASS\n");

    free(sm);
    free(recovered);

    return EXIT_SUCCESS;
}
