// Emit raw reference bytes straight from the frozen engine API.
#include "kt.h"
#include <stdio.h>
#include <string.h>
static void write_pcm(const int16_t *pcm, int n, void *out) {
    if (fwrite(pcm,sizeof *pcm,(size_t)n,out)!=(size_t)n)
        fprintf(stderr,"Short write\n");
}
int main(void) {
    char line[2048];
    kt_init();
    while(fgets(line,sizeof line,stdin)){
        line[strcspn(line,"\r\n")]=0;
        if(kt_say(line,0x5eed1234u,write_pcm,stdout)<=0 || ferror(stdout))return 1;
    }
    return ferror(stdin)||fflush(stdout);
}
