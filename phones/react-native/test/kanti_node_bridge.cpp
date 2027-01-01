/*
 * Host Node N-API bridge for testing @kantiai/react-native-kanti-tts
 * against the exact C++ core (cpp/KantiTtsCore.cpp) and unchanged C engine.
 */
#include <node_api.h>
#include <cstdint>
#include <string>
#include <vector>
#include "KantiTtsCore.hpp"

namespace {

std::string get_utf8(napi_env env, napi_value val) {
    size_t len = 0;
    napi_get_value_string_utf8(env, val, nullptr, 0, &len);
    std::string out(len, '\0');
    napi_get_value_string_utf8(env, val, out.data(), len + 1, &len);
    return out;
}

napi_value fn_warm_up(napi_env env, napi_callback_info info) {
    (void)info;
    kanti::warmUp();
    napi_value undef;
    napi_get_undefined(env, &undef);
    return undef;
}

napi_value fn_say_buffer(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value argv[3];
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    if (argc < 1) {
        napi_throw_error(env, "EINVAL", "text required");
        return nullptr;
    }
    std::string text = get_utf8(env, argv[0]);
    uint32_t seed = kanti::kDefaultSeed;
    if (argc >= 2) {
        napi_get_value_uint32(env, argv[1], &seed);
    }
    double speed = 1;
    if (argc >= 3) napi_get_value_double(env, argv[2], &speed);
    try {
        auto pcm = kanti::sayPcm(text, seed, static_cast<float>(speed));
        void *data = nullptr;
        napi_value buf = nullptr;
        size_t bytes = pcm.size() * sizeof(int16_t);
        napi_create_buffer_copy(env, bytes, pcm.data(), &data, &buf);
        return buf;
    } catch (const std::exception &ex) {
        napi_throw_error(env, "SYNTHESIS_FAILED", ex.what());
        return nullptr;
    }
}

napi_value fn_stream_chunks(napi_env env, napi_callback_info info) {
    size_t argc = 4;
    napi_value argv[4];
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    if (argc < 3) {
        napi_throw_error(env, "EINVAL", "text, seed, onChunk required");
        return nullptr;
    }
    std::string text = get_utf8(env, argv[0]);
    uint32_t seed = kanti::kDefaultSeed;
    napi_get_value_uint32(env, argv[1], &seed);
    napi_value cb = argv[2];
    double speed = 1;
    if (argc >= 4) napi_get_value_double(env, argv[3], &speed);
    napi_value global;
    napi_get_global(env, &global);

    try {
        int total = kanti::streamPcm(text, seed, [&](const int16_t *pcm, int count) {
            void *data = nullptr;
            napi_value buf = nullptr;
            napi_create_buffer_copy(env, static_cast<size_t>(count) * sizeof(int16_t), pcm, &data, &buf);
            napi_value res;
            napi_call_function(env, global, cb, 1, &buf, &res);
        }, static_cast<float>(speed));
        napi_value out;
        napi_create_int32(env, total, &out);
        return out;
    } catch (const std::exception &ex) {
        napi_throw_error(env, "SYNTHESIS_FAILED", ex.what());
        return nullptr;
    }
}

napi_value init_addon(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"warmUp", nullptr, fn_warm_up, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"sayBuffer", nullptr, fn_say_buffer, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"streamChunks", nullptr, fn_stream_chunks, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}

} // namespace

NAPI_MODULE(NODE_GYP_MODULE_NAME, init_addon)
