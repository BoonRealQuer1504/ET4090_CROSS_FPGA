#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include "CROSS.h"

void randombytes(unsigned char * x, unsigned long long xlen)
{
    fputs("FAIL: RNG called in Verify-only test\n", stderr);
    exit(90);
}
