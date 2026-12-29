#pragma once
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <functional>
#include <future>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

extern "C" int voice_render(const char*,uint32_t,void(*)(const int16_t*,int,void*),void*);
namespace kanti {
constexpr int sampleRate = 24000;
constexpr uint32_t defaultSeed = 0x5eed1234u;
using Samples = std::vector<int16_t>;
using Sink = std::function<void(const int16_t*,int)>;
struct Job {
    Samples samples;
    Sink onSamples;
    std::exception_ptr error;
    static void receive(const int16_t *p,int n,void *user) noexcept {
        Job& job=*static_cast<Job*>(user);
        if (job.error) return;
        try {
            if (job.onSamples) job.onSamples(p,n);
            else job.samples.insert(job.samples.end(),p,p+n);
        } catch (...) {job.error=std::current_exception();}
    }
};
inline std::future<Samples> stream(std::string text,Sink output,uint32_t seed=defaultSeed) {
    if(text.find_first_not_of(" \r\n\t")==std::string::npos || text.find('\0')!=std::string::npos)
        throw std::invalid_argument("Enter non-empty English text.");
    std::packaged_task<Samples()> task([text=std::move(text),seed,output=std::move(output)]{
        static std::mutex gate;
        std::lock_guard<std::mutex> lock(gate);
        Job job{{},output,{}};
        int status=voice_render(text.c_str(),seed,Job::receive,&job);
        if(job.error) std::rethrow_exception(job.error);
        if(status) throw std::runtime_error("No speech in line.");
        return std::move(job.samples);
    });
    auto result=task.get_future();
    std::thread(std::move(task)).detach();
    return result;
}
inline std::future<Samples> say(std::string text,uint32_t seed=defaultSeed) {
    return stream(std::move(text),{},seed);
}
inline float level(const Samples& data,size_t start) {
    if(start>=data.size())return 0;
    float sum=0;
    size_t end=std::min(data.size(),start+480);
    for(size_t i=start;i<end;i++){
        float x=data[i]/32768.f;
        sum+=x*x;
    }
    return std::min(1.f,6.f*std::sqrt(sum/(end-start)));
}
struct Pending {
    std::function<void(float)> loudness;
    std::future<Samples> next;
    Samples samples;
    void speak(std::string text,uint32_t seed=defaultSeed){next=kanti::say(std::move(text),seed);}
    bool ready(){return next.valid()&&next.wait_for(std::chrono::seconds(0))==std::future_status::ready;}
    void meter(size_t start){if(loudness)loudness(level(samples,start));}
};
}
