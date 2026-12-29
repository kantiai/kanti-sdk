module KantiTts

using Libdl

export SAMPLE_RATE, DEFAULT_SEED, HOP, KantiError, version, init, say, wav, wav_to_file, stream, speak

const SAMPLE_RATE = 24000
const DEFAULT_SEED = UInt32(0x5EED1234)
const HOP = 192

struct KantiError <: Exception
    code::Int32
    message::String
end

Base.showerror(io::IO, e::KantiError) = print(io, "KantiError(", e.code, "): ", e.message)

const _LIB_LOCK = ReentrantLock()
const _LIB_PATH = Ref{String}("")
const _LIB_HANDLE = Ref{Ptr{Cvoid}}(C_NULL)

function library_path()::String
    lock(_LIB_LOCK) do
        if !isempty(_LIB_PATH[])
            return _LIB_PATH[]
        end
        env_p = get(ENV, "KANTI_LIB", "")
        if !isempty(env_p) && isfile(env_p)
            _LIB_PATH[] = env_p
            return env_p
        end
        ext = Sys.isapple() ? "libkanti.dylib" : (Sys.iswindows() ? "kanti.dll" : "libkanti.so.1")
        local_p = normpath(joinpath(@__DIR__, "..", "..", "c", "build", ext))
        _LIB_PATH[] = isfile(local_p) ? local_p : ext
        return _LIB_PATH[]
    end
end

function set_library_path!(path::AbstractString)
    lock(_LIB_LOCK) do
        if _LIB_HANDLE[] != C_NULL
            Libdl.dlclose(_LIB_HANDLE[])
            _LIB_HANDLE[] = C_NULL
        end
        _LIB_PATH[] = String(path)
        return _LIB_PATH[]
    end
end

function _handle()::Ptr{Cvoid}
    lock(_LIB_LOCK) do
        if _LIB_HANDLE[] == C_NULL
            _LIB_HANDLE[] = Libdl.dlopen(library_path())
        end
        return _LIB_HANDLE[]
    end
end

_sym(name::Symbol)::Ptr{Cvoid} = Libdl.dlsym(_handle(), name)

function _strerror(err::Int32)::String
    ptr = ccall(_sym(:kanti_strerror), Cstring, (Cint,), err)
    return unsafe_string(ptr)
end

function _check(err::Int32)
    err == 0 || throw(KantiError(err, _strerror(err)))
end

function version()::String
    ptr = ccall(_sym(:kanti_version), Cstring, ())
    return unsafe_string(ptr)
end

function init()
    _check(ccall(_sym(:kanti_init), Cint, ()))
    return nothing
end

function say(text::AbstractString; seed::Integer = DEFAULT_SEED)::Vector{Int16}
    isempty(strip(text)) && throw(KantiError(Int32(-2), "text must not be empty"))
    out_ptr = Ref{Ptr{Int16}}(C_NULL)
    out_len = Ref{Csize_t}(0)
    err = ccall(
        _sym(:kanti_say),
        Cint,
        (Cstring, UInt32, Ptr{Ptr{Int16}}, Ptr{Csize_t}),
        String(text),
        UInt32(seed),
        out_ptr,
        out_len,
    )
    if err != 0
        out_ptr[] != C_NULL && ccall(_sym(:kanti_free), Cvoid, (Ptr{Cvoid},), out_ptr[])
        _check(err)
    end
    try
        n = Int(out_len[])
        res = Vector{Int16}(undef, n)
        if n > 0
            unsafe_copyto!(pointer(res), out_ptr[], n)
        end
        return res
    finally
        ccall(_sym(:kanti_free), Cvoid, (Ptr{Cvoid},), out_ptr[])
    end
end

function wav(text::AbstractString; seed::Integer = DEFAULT_SEED)::Vector{UInt8}
    isempty(strip(text)) && throw(KantiError(Int32(-2), "text must not be empty"))
    out_ptr = Ref{Ptr{UInt8}}(C_NULL)
    out_len = Ref{Csize_t}(0)
    err = ccall(
        _sym(:kanti_wav),
        Cint,
        (Cstring, UInt32, Ptr{Ptr{UInt8}}, Ptr{Csize_t}),
        String(text),
        UInt32(seed),
        out_ptr,
        out_len,
    )
    if err != 0
        out_ptr[] != C_NULL && ccall(_sym(:kanti_free), Cvoid, (Ptr{Cvoid},), out_ptr[])
        _check(err)
    end
    try
        n = Int(out_len[])
        res = Vector{UInt8}(undef, n)
        if n > 0
            unsafe_copyto!(pointer(res), out_ptr[], n)
        end
        return res
    finally
        ccall(_sym(:kanti_free), Cvoid, (Ptr{Cvoid},), out_ptr[])
    end
end

function wav_to_file(text::AbstractString, path::AbstractString; seed::Integer = DEFAULT_SEED)
    isempty(strip(text)) && throw(KantiError(Int32(-2), "text must not be empty"))
    err = ccall(
        _sym(:kanti_wav_to_file),
        Cint,
        (Cstring, UInt32, Cstring),
        String(text),
        UInt32(seed),
        String(path),
    )
    _check(err)
    return path
end

mutable struct _StreamState
    fn::Any
    exc::Any
end

function _stream_trampoline(pcm::Ptr{Int16}, count::Csize_t, user::Ptr{Cvoid})::Cint
    st = unsafe_pointer_to_objref(user)::_StreamState
    try
        chunk = unsafe_wrap(Vector{Int16}, pcm, Int(count); own = false)
        res = st.fn(chunk)
        return (res === false) ? Cint(1) : Cint(0)
    catch e
        st.exc = e
        return Cint(1)
    end
end

function stream(on_samples, text::AbstractString; seed::Integer = DEFAULT_SEED)::Int
    isempty(strip(text)) && throw(KantiError(Int32(-2), "text must not be empty"))
    st = _StreamState(on_samples, nothing)
    cb = @cfunction(_stream_trampoline, Cint, (Ptr{Int16}, Csize_t, Ptr{Cvoid}))
    r = GC.@preserve st begin
        ccall(
            _sym(:kanti_stream),
            Cint,
            (Cstring, UInt32, Ptr{Cvoid}, Ptr{Cvoid}),
            String(text),
            UInt32(seed),
            cb,
            pointer_from_objref(st),
        )
    end
    st.exc !== nothing && throw(st.exc)
    r < 0 && _check(r)
    return Int(r)
end

"""
    speak(text; seed = DEFAULT_SEED) -> Task

Synthesize speech and play it asynchronously on a background task using the OS audio player.
"""
function speak(text::AbstractString; seed::Integer = DEFAULT_SEED)::Task
    data = wav(text; seed = seed)
    return @async begin
        path, io = mktemp()
        wav_path = path * ".wav"
        try
            close(io)
            rm(path; force = true)
            write(wav_path, data)
            if Sys.isapple() && Sys.which("afplay") !== nothing
                run(`afplay $wav_path`)
            elseif Sys.which("pw-play") !== nothing
                run(`pw-play $wav_path`)
            elseif Sys.which("paplay") !== nothing
                run(`paplay $wav_path`)
            elseif Sys.which("aplay") !== nothing
                run(`aplay -q $wav_path`)
            else
                error("no platform audio player found (afplay, pw-play, paplay, aplay)")
            end
        finally
            rm(wav_path; force = true)
        end
    end
end

end # module KantiTts
