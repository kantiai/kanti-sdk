// The worker owns PCM, with a single Lua consumer on the game thread.
#ifdef KANTI_DEFOLD
#ifndef DLIB_LOG_DOMAIN
#define DLIB_LOG_DOMAIN "KantiTiny"
#endif
#include <dmsdk/extension/extension.hpp>
extern "C" {
#include <dmsdk/lua/lua.h>
#include <dmsdk/lua/lauxlib.h>
}
#else
extern "C" {
#include <lua.h>
#include <lauxlib.h>
}
#endif
#include <string>
#include <cmath>
#include <mutex>
#include <thread>
#include <memory>
#include <deque>
#include <cstdint>
#include <fstream>

extern "C" int voice_render(const char*,uint32_t,void(*)(const int16_t*,int,void*),void*);
namespace {
struct Job {
    std::mutex lock;
    std::deque<std::string> parts;
    std::string audio, levels, path;
    int status=0;
    bool streaming=false;
};
using Handle = std::shared_ptr<Job>;
std::mutex gate;
void receive(const int16_t* p,int n,void* u) {
    Job& job=*static_cast<Job*>(u);
    if(job.streaming){
        std::lock_guard<std::mutex> guard(job.lock);
        job.parts.emplace_back(reinterpret_cast<const char*>(p),n*2);
        return;
    }
    job.audio.append(reinterpret_cast<const char*>(p),2*n);
    double sum=0;
    for(int i=0;i<n;++i)sum+=double(p[i])*p[i];
    double rms=6*std::sqrt(sum/n)/32768;
    job.levels.push_back(char(rms>1?255:255*rms));
}
void le(std::string& s,uint32_t v,int count){
    for(int i=0;i<count;i++){s.push_back(char(v&255));v>>=8;}
}
void produce(Handle job,std::string line,uint32_t seed){
    int rc;
    {
        std::lock_guard<std::mutex> guard(gate);
        rc=voice_render(line.c_str(),seed,receive,job.get());
    }
    if(rc==0 && !job->streaming){
        std::string h="RIFF";
        le(h,job->audio.size()+36,4);
        h+="WAVEfmt ";
        le(h,16,4);le(h,1,2);le(h,1,2);le(h,24000,4);le(h,48000,4);
        le(h,2,2);le(h,16,2);h+="data";le(h,job->audio.size(),4);
        job->audio.insert(0,h);
        if(!job->path.empty()){
            std::ofstream out(job->path.c_str(),std::ios::binary);
            out.write(job->audio.data(),job->audio.size());
            out.close();
            if(!out)rc=-2;
            job->audio.clear();
        }
    }
    std::lock_guard<std::mutex> guard(job->lock);
    job->status=rc?rc:1;
}
int start(lua_State* L){
    size_t n=0;
    const char* text=luaL_checklstring(L,1,&n);
    double value=luaL_optnumber(L,2,0x5eed1234);
    bool stream=lua_toboolean(L,3);
    const char* path=luaL_optstring(L,4,"");
    if(!n || std::string(text,n).find_first_not_of(" \t\n\r")==std::string::npos)
        return luaL_argerror(L,1,"Enter non-empty English text.");
    if(!(value>=0 && value<=4294967295.0 && value==std::floor(value)))
        return luaL_argerror(L,2,"Use an unsigned 32-bit seed.");
    void* mem=lua_newuserdata(L,sizeof(Handle));
    Handle* job=new(mem) Handle(new Job);
    luaL_getmetatable(L,"kanti.job");
    lua_setmetatable(L,-2);
    (*job)->streaming=stream;
    (*job)->path=path;
    std::thread(produce,*job,std::string(text,n),uint32_t(value)).detach();
    return 1;
}
int poll(lua_State* L){
    auto handle=static_cast<Handle*>(luaL_checkudata(L,1,"kanti.job"));
    Job& job=**handle;
    std::string block;
    int status;
    {
        std::lock_guard<std::mutex> guard(job.lock);
        status=job.status;
        if(!job.parts.empty()){
            block.swap(job.parts.front());
            job.parts.pop_front();
        }
    }
    if(!block.empty()){
        lua_pushliteral(L,"samples");
        lua_pushlstring(L,block.data(),block.size());return 2;
    }
    if(!status)return 0;
    if(status<0)return luaL_error(L,status==-2?"Cannot write WAV.":"No speech in line.");
    lua_pushliteral(L,"done");
    lua_pushlstring(L,job.audio.data(),job.audio.size());
    lua_pushlstring(L,job.levels.data(),job.levels.size());
    return 3;
}
int release(lua_State* L){
    static_cast<Handle*>(lua_touserdata(L,1))->~Handle();
    return 0;
}
int openVoice(lua_State* L){
    luaL_newmetatable(L,"kanti.job");
    lua_pushcfunction(L,release);lua_setfield(L,-2,"__gc");lua_pop(L,1);
    lua_newtable(L);
    lua_pushcfunction(L,start);lua_setfield(L,-2,"start");
    lua_pushcfunction(L,poll);lua_setfield(L,-2,"poll");
    return 1;
}
}
#ifdef KANTI_DEFOLD
static dmExtension::Result InitKanti(dmExtension::Params* p){
    openVoice(p->m_L);
    lua_setglobal(p->m_L,"kanti_native");
    return dmExtension::RESULT_OK;
}
static dmExtension::Result RegisterKanti(dmExtension::HExtension e){
    dmExtension::SetInitializeFn(e,InitKanti);
    return dmExtension::RESULT_OK;
}
DM_DECLARE_EXTENSION(Kanti, RegisterKanti, 0);
#else
#ifdef _WIN32
#define KANTI_OPEN extern "C" __declspec(dllexport) int
#else
#define KANTI_OPEN extern "C" __attribute__((visibility("default"))) int
#endif
KANTI_OPEN luaopen_kanti_native(lua_State* L){return openVoice(L);}
KANTI_OPEN luaopen_plugin_kanti(lua_State* L){return openVoice(L);}
#endif
