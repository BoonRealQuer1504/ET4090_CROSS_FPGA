#ifndef P541_SIGN_PROBE_LAYOUT_H
#define P541_SIGN_PROBE_LAYOUT_H

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "api.h"

/*
 * Native CROSS API:
 *     message || signature
 *
 * Existing probe-local format:
 *     signature || message
 *
 * Only the test harness converts the layout.
 * All signature bytes remain unchanged.
 */

static int p541_probe_sign(
    unsigned char *sm,
    unsigned long long *smlen,
    const unsigned char *m,
    unsigned long long mlen,
    const unsigned char *sk)
{
    if (mlen > SIZE_MAX - CRYPTO_BYTES)
        return -1;

    size_t n = (size_t)mlen;
    size_t total = n + CRYPTO_BYTES;

    unsigned char *native = malloc(total);

    if (!native)
        return -1;

    unsigned long long native_len = 0;

    int rc = crypto_sign(
        native, &native_len, m, mlen, sk
    );

    if (rc != 0 ||
        native_len != total ||
        memcmp(native, m, n) != 0) {

        fprintf(
            stderr,
            "FAIL: native CROSS message-first layout\n"
        );

        free(native);
        return -1;
    }

    memcpy(sm, native + n, CRYPTO_BYTES);
    memcpy(sm + CRYPTO_BYTES, native, n);

    *smlen = native_len;

    free(native);
    return 0;
}

static int p541_probe_open(
    unsigned char *m,
    unsigned long long *mlen,
    const unsigned char *sm,
    unsigned long long smlen,
    const unsigned char *pk)
{
    if (smlen < CRYPTO_BYTES || smlen > SIZE_MAX)
        return -1;

    size_t total = (size_t)smlen;
    size_t n = total - CRYPTO_BYTES;

    unsigned char *native = malloc(total);

    if (!native)
        return -1;

    memcpy(native, sm + CRYPTO_BYTES, n);
    memcpy(native + n, sm, CRYPTO_BYTES);

    int rc = crypto_sign_open(
        m, mlen, native, smlen, pk
    );

    free(native);
    return rc;
}

#define crypto_sign p541_probe_sign
#define crypto_sign_open p541_probe_open

#endif
