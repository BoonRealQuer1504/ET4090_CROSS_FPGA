#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "parameters.h"
#include "seedtree.h"
#include "merkle_tree.h"

#define S SEED_LENGTH_BYTES
#define D HASH_DIGEST_LENGTH

#ifdef NO_TREES
#define CAPACITY W
#define FAST 1
#else
#define CAPACITY TREE_NODES_TO_STORE
#define FAST 0
#endif

static uint8_t root_seed[S];
static uint8_t salt[SALT_LENGTH_BYTES];
static uint8_t challenge[T];

static uint8_t seeds[T*S];
static uint8_t rebuilt[T*S];

static uint8_t leaves[T][D];
static uint8_t partial[T][D];

static uint8_t root[D];
static uint8_t root2[D];

static uint8_t path[CAPACITY*S];
static uint8_t proof[CAPACITY*D];

#ifndef NO_TREES
static uint8_t seed_tree[NUM_NODES_SEED_TREE*S];
static uint8_t rebuilt_tree[NUM_NODES_SEED_TREE*S];
static uint8_t hash_tree[NUM_NODES_MERKLE_TREE*D];
#endif

static int readhex(uint8_t *dst, size_t n) {
    unsigned v;

    for (size_t i = 0; i < n; i++) {
        if (scanf("%2x", &v) != 1)
            return 0;

        dst[i] = (uint8_t)v;
    }

    return 1;
}

static void hexprint(
    const char *name,
    const uint8_t *src,
    size_t n
) {
    printf("%s ", name);

    for (size_t i = 0; i < n; i++)
        printf("%02x", (unsigned)src[i]);

    printf("\n");
}

static void init_partial(void) {
    memset(partial, 0, sizeof(partial));

    for (int i = 0; i < T; i++) {
        if (challenge[i] == 0)
            memcpy(partial[i], leaves[i], D);
    }
}

int main(int argc, char **argv) {
    (void)argv;

    printf("META %d %d %d %d %d %d\n",
           T, W, S, D, CAPACITY, FAST);

    if (argc > 1)
        return 0;

    if (!readhex(root_seed, sizeof(root_seed)) ||
        !readhex(salt, sizeof(salt)) ||
        !readhex(&leaves[0][0], sizeof(leaves)) ||
        !readhex(challenge, sizeof(challenge)))
        return 1;

    int weight = 0;

    for (int i = 0; i < T; i++) {
        if (challenge[i] > 1)
            return 2;
        weight += challenge[i];
    }

    if (weight != W)
        return 3;

    int np, nq, seed_ok, root_ok;
    int bad_seed = -1;
    int bad_hash = -1;

    init_partial();

#ifdef NO_TREES

    seed_leaves(seeds, root_seed, salt);

    np = seed_path(path, seeds, challenge);

    seed_ok = rebuild_leaves(
        rebuilt, challenge, path
    );

    tree_root(root, leaves);

    nq = tree_proof(proof, leaves, challenge);

    root_ok = recompute_root(
        root2, partial, proof, challenge
    );

#else

    gen_seed_tree(seed_tree, root_seed, salt);
    seed_leaves(seeds, seed_tree);

    np = seed_path(path, seed_tree, challenge);

    seed_ok = rebuild_tree(
        rebuilt_tree, challenge, path, salt
    );

    seed_leaves(rebuilt, rebuilt_tree);

    tree_root(root, hash_tree, leaves);

    nq = tree_proof(proof, hash_tree, challenge);

    root_ok = recompute_root(
        root2, partial, proof, challenge
    );

#endif

    if (!seed_ok || !root_ok ||
        memcmp(root, root2, D) != 0 ||
        np < 0 || np > CAPACITY ||
        nq < 0 || nq > CAPACITY)
        return 4;

    for (int i = 0; i < T; i++) {
        if (challenge[i] &&
            memcmp(seeds+i*S, rebuilt+i*S, S) != 0)
            return 5;
    }

    printf("COUNTS %d %d\n", np, nq);

    hexprint("SEEDS", seeds, sizeof(seeds));
    hexprint("REBUILT", rebuilt, sizeof(rebuilt));
    hexprint("ROOT", root, sizeof(root));
    hexprint("ROOT2", root2, sizeof(root2));

#ifndef NO_TREES
    hexprint("SEED_TREE", seed_tree, sizeof(seed_tree));
    hexprint("HASH_TREE", hash_tree, sizeof(hash_tree));

    if (np < CAPACITY) {
        path[np*S] = 1;

        memset(rebuilt_tree, 0, sizeof(rebuilt_tree));

        bad_seed = rebuild_tree(
            rebuilt_tree, challenge, path, salt
        );

        path[np*S] = 0;
    }

    if (nq < CAPACITY) {
        proof[nq*D] = 1;
        init_partial();

        bad_hash = recompute_root(
            root2, partial, proof, challenge
        );

        proof[nq*D] = 0;
    }
#endif

    hexprint("PATH", path, sizeof(path));
    hexprint("PROOF", proof, sizeof(proof));

    printf("BAD_PADDING %d %d\n", bad_seed, bad_hash);

    return 0;
}
