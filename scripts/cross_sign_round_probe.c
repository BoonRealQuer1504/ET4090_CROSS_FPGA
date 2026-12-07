#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include "CROSS.h"

static void emit(unsigned kind,unsigned idx,unsigned data) {
    printf("%u %u %x\n",kind,idx,data);
}

#include "CROSS_round_trace.c"

static uint8_t rng[SEED_LENGTH_BYTES+SALT_LENGTH_BYTES];
static size_t used;
static unsigned calls;

void randombytes(unsigned char *x,unsigned long long n) {
    if(calls>=2 || n!=(calls?SALT_LENGTH_BYTES:SEED_LENGTH_BYTES) ||
       used+n>sizeof(rng)) abort();

    memcpy(x,rng+used,n);
    used+=n;
    calls++;
}

static void read_hex(uint8_t *p,size_t n) {
    for(size_t i=0;i<n;i++) {
        unsigned v;
        if(scanf("%2x",&v)!=1) exit(2);
        p[i]=(uint8_t)v;
    }
}

int main(void) {
    sk_t sk;
    CROSS_sig_t *sig=malloc(sizeof(*sig));
    unsigned len;

    if(!sig || scanf("%u",&len)!=1) return 2;

    uint8_t *msg=malloc(len?len:1);
    if(!msg) return 2;

    read_hex(sk.seed_sk,sizeof(sk.seed_sk));
    read_hex(rng,sizeof(rng));
    read_hex(msg,len);

    printf("META %u %u %u %u %u %u %u\n",
        (unsigned)T,(unsigned)N,
        (unsigned)K,(unsigned)KEYPAIR_SEED_LENGTH_BYTES,
        (unsigned)ROUND_UP(BITS_N_FP_CT_RNG,8)/8,
#if defined(RSDPG)
        (unsigned)M,(unsigned)ROUND_UP(BITS_M_FZ_CT_RNG,8)/8
#else
        0u,(unsigned)ROUND_UP(BITS_N_FZ_CT_RNG,8)/8
#endif
    );

    CROSS_sign(&sk,(const char *)msg,len,sig);

    if(used!=sizeof(rng) || calls!=2) return 3;

    printf("SIG ");

    for(size_t i=0;i<sizeof(*sig);i++)
        printf("%02x",((uint8_t*)sig)[i]);

    puts("");

    free(msg);
    free(sig);

    return 0;
}
