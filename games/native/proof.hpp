#include <fstream>
#include <iostream>
#include <sstream>
int main(){
    std::ifstream lines("test/sentences.txt"), expected("test/expected.txt");
    unsigned i=0;
    std::string text;
    while(std::getline(lines,text)) {
        auto pcm=kanti::say(text).get();
        uint32_t h=2166136261u;
        for(uint16_t x:pcm){h=(h^(x&255))*16777619u;h=(h^(x>>8))*16777619u;}
        unsigned id,n,sum;
        if(!(expected>>id>>n>>sum)||id!=++i||n!=pcm.size()||sum!=h)return 1;
        if(i==1){
            kanti::Samples other;
            kanti::stream(text,[&](const int16_t* p,int count){other.insert(other.end(),p,p+count);}).get();
            if(other!=pcm)return 2;
        }
    }
    try { kanti::say(" ");return 3;}catch(const std::invalid_argument&){}
    if(i!=50)return 4;
    std::cout<<"50/50, stream and empty passed\n";
}
