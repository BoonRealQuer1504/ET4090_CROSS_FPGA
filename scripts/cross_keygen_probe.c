#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "CROSS.h"
#include "csprng_hash.h"

static unsigned char seed[KEYPAIR_SEED_LENGTH_BYTES];
static unsigned calls;

void randombytes(unsigned char *x, unsigned long long n) {
    if (++calls != 1 || n != sizeof(seed)) exit(2);
    memcpy(x, seed, sizeof(seed));
}

static void hex(const unsigned char *x, size_t n) {
    for (size_t i=0; i<n; ++i) printf("%02x", x[i]);
    putchar('\n');
}

int main(int argc, char **argv) {
    (void)argv;

#if defined(RSDPG)
    unsigned m=M, wb=(BITS_W_CT_RNG+7)/8;
    unsigned eb=(BITS_M_FZ_CT_RNG+7)/8;
#else
    unsigned m=0, wb=0, eb=(BITS_N_FZ_CT_RNG+7)/8;
#endif

    if (argc>1) {
        printf("%u %u %u %u %u %u %u %u %u %u %u %u\n",
            P,Z,N,K,m,T,
            KEYPAIR_SEED_LENGTH_BYTES,
            CSPRNG_DOMAIN_SEP_CONST,
            (BITS_V_CT_RNG+7)/8,
            wb,eb,DENSELY_PACKED_FP_SYN_SIZE);
        return 0;
    }

    for (size_t i=0; i<sizeof(seed); ++i) {
        unsigned b;
        if (scanf("%2x",&b)!=1) return 3;
        seed[i]=(unsigned char)b;
    }

    sk_t sk;
    pk_t pk;

    CROSS_keygen(&sk,&pk);

    if (calls!=1 ||
        memcmp(sk.seed_sk,seed,sizeof(seed))) return 4;

    hex(sk.seed_sk,sizeof(sk.seed_sk));
    hex(pk.seed_pk,sizeof(pk.seed_pk));
    hex(pk.s,sizeof(pk.s));

    return 0;
}
