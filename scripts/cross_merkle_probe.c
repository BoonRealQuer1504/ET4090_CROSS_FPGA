#include <stdint.h>
#include <stdio.h>
#include "parameters.h"
#include "merkle_tree.h"

static uint8_t leaves[T][HASH_DIGEST_LENGTH];
static uint8_t root[HASH_DIGEST_LENGTH];

#ifndef NO_TREES
static uint8_t tree[
    NUM_NODES_MERKLE_TREE * HASH_DIGEST_LENGTH
];
#endif

static void hexprint(
    const char *label,
    const uint8_t *data,
    size_t len
) {
    printf("%s ", label);
    for (size_t i = 0; i < len; i++)
        printf("%02x", (unsigned)data[i]);
    printf("\n");
}

int main(void) {
    unsigned x;

    for (size_t i = 0; i < T; i++) {
        for (size_t j = 0; j < HASH_DIGEST_LENGTH; j++) {
            if (scanf("%2x", &x) != 1)
                return 1;
            leaves[i][j] = (uint8_t)x;
        }
    }

#if defined(NO_TREES)

    printf("META %d %d %d 1 %u\n",
           T, HASH_DIGEST_LENGTH, T + 5,
           (unsigned)HASH_DOMAIN_SEP_CONST);

    printf("LEAF 5 %d\n", T);

    int child = 5;

    for (int i = 0; i < 4; i++) {
        int count = T / 4 + (i < T % 4);
        printf("JOB %d 1 %d %d 0\n",
               i + 1, child, count);
        child += count;
    }

    printf("JOB 0 1 1 4 0\n");

    tree_root(root, leaves);
    hexprint("ROOT", root, sizeof(root));

#else

    const uint16_t npl[LOG2(T) + 1] =
        TREE_NODES_PER_LEVEL;

    const uint16_t off[LOG2(T) + 1] =
        TREE_OFFSETS;

    const uint16_t lsi[TREE_SUBROOTS] =
        TREE_LEAVES_START_INDICES;

    const uint16_t cons[TREE_SUBROOTS] =
        TREE_CONSECUTIVE_LEAVES;

    printf("META %d %d %d 0 %u\n",
           T, HASH_DIGEST_LENGTH,
           NUM_NODES_MERKLE_TREE,
           (unsigned)HASH_DOMAIN_SEP_CONST);

    for (int i = 0; i < TREE_SUBROOTS; i++)
        printf("LEAF %u %u\n",
               (unsigned)lsi[i], (unsigned)cons[i]);

    int start = lsi[0];

    for (int level = LOG2(T); level > 0; level--) {
        int child = start + npl[level] - 2;

        int parent = (child - 1) / 2
                   + (off[level - 1] >> 1);

        printf("JOB %d %d %d 2 1\n",
               parent, npl[level] / 2, child);

        start -= npl[level - 1];
    }

    tree_root(root, tree, leaves);

    hexprint("ROOT", root, sizeof(root));
    hexprint("TREE", tree, sizeof(tree));

#endif

    return 0;
}
