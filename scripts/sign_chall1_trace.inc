    printf("BUDGET %u\n",
           (unsigned)ROUND_UP(BITS_CHALL_1_FPSTAR_CT_RNG,8)/8);

    printf("C0 ");
    for(size_t j=0;j<sizeof(cmt_0);j++)
        printf("%02x",((const uint8_t*)cmt_0)[j]);
    puts("");

    printf("C1 ");
    for(size_t j=0;j<sizeof(cmt_1);j++)
        printf("%02x",cmt_1[j]);
    puts("");

    printf("D0 ");
    for(size_t j=0;j<HASH_DIGEST_LENGTH;j++)
        printf("%02x",digest_cmt0_cmt1[j]);
    puts("");

    printf("D1 ");
    for(size_t j=0;j<HASH_DIGEST_LENGTH;j++)
        printf("%02x",digest_cmt0_cmt1[HASH_DIGEST_LENGTH+j]);
    puts("");

    printf("DC ");
    for(size_t j=0;j<HASH_DIGEST_LENGTH;j++)
        printf("%02x",sig->digest_cmt[j]);
    puts("");

    printf("DM ");
    for(size_t j=0;j<HASH_DIGEST_LENGTH;j++)
        printf("%02x",digest_msg_cmt_salt[j]);
    puts("");

    printf("DH ");
    for(size_t j=0;j<HASH_DIGEST_LENGTH;j++)
        printf("%02x",digest_chall_1[j]);
    puts("");

    printf("CH ");
    for(size_t j=0;j<T;j++)
        printf("%04x",(unsigned)chall_1[j]);
    puts("");
