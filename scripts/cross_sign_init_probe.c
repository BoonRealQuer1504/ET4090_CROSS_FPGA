#include <stdio.h>
#include <stdlib.h>
#include "CROSS.c"

void randombytes(unsigned char *x, unsigned long long n) {
    (void)x;
    (void)n;
    abort();
}

static void read_hex(uint8_t *x, size_t n) {
    for(size_t i=0; i<n; i++) {
        unsigned b;
        if(scanf("%2x", &b)!=1) exit(2);
        x[i]=(uint8_t)b;
    }
}

static void emit(unsigned kind, unsigned idx, uint32_t data) {
    printf("%u %u %08x\n", kind, idx, (unsigned)data);
}

int main(void) {
    uint8_t sk[KEYPAIR_SEED_LENGTH_BYTES];
    uint8_t root[SEED_LENGTH_BYTES];
    uint8_t salt[SALT_LENGTH_BYTES];

    uint8_t pair[2*KEYPAIR_SEED_LENGTH_BYTES];
    uint8_t leaves[T*SEED_LENGTH_BYTES];

    FP_ELEM V[K][N-K];
    FZ_ELEM e[N];

    read_hex(sk, sizeof(sk));
    read_hex(root, sizeof(root));
    read_hex(salt, sizeof(salt));

    CSPRNG_STATE_T cs;

    csprng_initialize(
        &cs, sk, sizeof(sk),
        CSPRNG_DOMAIN_SEP_CONST+3*T+1
    );

    csprng_randombytes(pair, sizeof(pair), &cs);

#if defined(RSDPG)
    FZ_ELEM Wm[M][N-M], eG[M];

    expand_sk(e, eG, V, Wm, sk);

    unsigned m=M;
#else
    expand_sk(e, V, sk);

    unsigned m=0;
#endif

#if defined(NO_TREES)
    seed_leaves(leaves, root, salt);
#else
    uint8_t tree[
        NUM_NODES_SEED_TREE*SEED_LENGTH_BYTES
    ]={0};

    gen_seed_tree(tree, root, salt);
    seed_leaves(leaves, tree);
#endif

    printf("%u %u %u %u %u %u %u\n",
        (unsigned)sizeof(sk),
        (unsigned)sizeof(root),
        (unsigned)sizeof(salt),
        (unsigned)N,
        (unsigned)K,
        m,
        (unsigned)T
    );

    for(unsigned i=0; i<sizeof(pair); i++)
        emit(0, i, pair[i]);

#if defined(RSDPG)
    for(unsigned i=0; i<M; i++)
        for(unsigned j=0; j<N-M; j++)
            emit(1, i*(N-M)+j, Wm[i][j]);
#endif

    for(unsigned i=0; i<K; i++)
        for(unsigned j=0; j<N-K; j++)
            emit(2, i*(N-K)+j, V[i][j]);

#if defined(RSDPG)
    for(unsigned i=0; i<M; i++)
        emit(3, i, eG[i]);

    for(unsigned i=0; i<N; i++)
        emit(4, i, e[i]);
#else
    for(unsigned i=0; i<N; i++)
        emit(3, i, e[i]);
#endif

    for(unsigned i=0; i<sizeof(leaves); i+=4) {
        uint32_t word =
            (uint32_t)leaves[i] |
            ((uint32_t)leaves[i+1]<<8) |
            ((uint32_t)leaves[i+2]<<16) |
            ((uint32_t)leaves[i+3]<<24);

        emit(5, i/4, word);
    }

    return 0;
}
