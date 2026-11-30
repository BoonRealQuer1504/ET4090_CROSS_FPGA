#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

#include "parameters.h"
#include "seedtree.h"

static void dump_hex(const unsigned char *data, size_t len)
{
    for (size_t i = 0; i < len; i++)
        printf("%02x", (unsigned int)data[i]);

    printf("\n");
}

int main(int argc, char **argv)
{
    if (argc != 2)
        return 1;

    unsigned int test_id = (unsigned int)atoi(argv[1]);

    unsigned char root[SEED_LENGTH_BYTES];
    unsigned char salt[SALT_LENGTH_BYTES];

    unsigned char leaves[T * SEED_LENGTH_BYTES];

    for (size_t i = 0; i < sizeof(root); i++)
        root[i] = (unsigned char)(i + 17 * test_id);

    for (size_t i = 0; i < sizeof(salt); i++)
        salt[i] = (unsigned char)(0xa5 + 3 * i + 29 * test_id);

    printf("%u %u %u\n",
           (unsigned int)T,
           (unsigned int)SEED_LENGTH_BYTES,
           (unsigned int)SALT_LENGTH_BYTES);

#if defined(NO_TREES)

    seed_leaves(leaves, root, salt);

    printf("-\n");

#else

    unsigned char tree[
        NUM_NODES_SEED_TREE * SEED_LENGTH_BYTES
    ];

    gen_seed_tree(tree, root, salt);

    seed_leaves(leaves, tree);

    dump_hex(tree, sizeof(tree));

#endif

    dump_hex(leaves, sizeof(leaves));

    return 0;
}
