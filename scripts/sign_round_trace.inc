        if(i==0 || i==T/2 || i==T-1) {
            printf("ROUND %u\n",(unsigned)i);

#if defined(RSDPG)
            for(unsigned j=0;j<M;j++)
                emit(0,j,e_G_bar_prime[j]);
#else
            for(unsigned j=0;j<N;j++)
                emit(0,j,e_bar_prime[i][j]);
#endif

            for(unsigned j=0;j<N;j++)
                emit(1,j,u_prime[i][j]);

#if defined(RSDPG)
            for(unsigned j=0;j<N;j++)
                emit(2,j,e_bar_prime[i][j]);

            for(unsigned j=0;j<M;j++)
                emit(3,j,v_G_bar[i][j]);
#endif

            for(unsigned j=0;j<N;j++)
                emit(4,j,v_bar[i][j]);

            for(unsigned j=0;j<N;j++)
                emit(5,j,v[j]%P);

            for(unsigned j=0;j<N;j++)
                emit(6,j,u[j]%P);

            for(unsigned j=0;j<N-K;j++)
                emit(7,j,s_prime[j]);

            for(unsigned j=0;j<(unsigned)offset_salt;j++)
                emit(8,j,cmt_0_i_input[j]);

            for(unsigned j=0;j<HASH_DIGEST_LENGTH;j++)
                emit(9,j,cmt_0[i][j]);

            for(unsigned j=0;j<HASH_DIGEST_LENGTH;j++)
                emit(10,j,cmt_1[i*HASH_DIGEST_LENGTH+j]);
        }
