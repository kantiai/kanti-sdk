#include <stdio.h>
#include <stdint.h>
#include <string.h>
extern int voice_render(const char*,uint32_t,void(*)(const int16_t*,int,void*),void*);
static uint32_t h,n;
static void sink(const int16_t *p,int count,void *u) {
    n+=count;
    const unsigned char *b=(const unsigned char*)p;
    for(int i=0;i<count*2;i++) h=(h^b[i])*16777619u;
}
int main(void){
    char line[4096]; int i=0;
    while(fgets(line,sizeof line,stdin)){
        line[strcspn(line,"\r\n")]=0;
        n=0;h=2166136261u;
        if(voice_render(line,0x5eed1234u,sink,NULL))return 1;
        printf("%d %u %u\n",++i,n,h);
    }
    return i==50?0:1;
}
