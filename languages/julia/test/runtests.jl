pushfirst!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))
using KantiTts

function fnv1a_pcm(pcm::AbstractVector{Int16}, sum::UInt32 = UInt32(2166136261))
    @inbounds for s in pcm
        v = reinterpret(UInt16, s)
        sum = (sum ⊻ UInt32(v & 0x00ff)) * UInt32(16777619)
        sum = (sum ⊻ UInt32(v >> 8)) * UInt32(16777619)
    end
    return sum
end

function fnv1a_bytes(buf::AbstractVector{UInt8})
    sum = UInt32(2166136261)
    @inbounds for b in buf
        sum = (sum ⊻ UInt32(b)) * UInt32(16777619)
    end
    return sum
end

function main(args)
    if length(args) >= 1
        KantiTts.set_library_path!(args[1])
    end
    sent_path = length(args) >= 2 ? args[2] : joinpath(@__DIR__, "..", "..", "test", "sentences.txt")
    exp_path = length(args) >= 3 ? args[3] : joinpath(@__DIR__, "..", "..", "test", "expected.txt")

    @assert SAMPLE_RATE == 24000
    @assert DEFAULT_SEED == 0x5EED1234

    # Empty text error
    got_empty = false
    try
        say("   \t\n")
    catch e
        got_empty = (e isa KantiError && e.code == -2)
    end
    @assert got_empty

    # Early abort
    abort_calls = Ref(0)
    got_abort = false
    try
        stream("Hello, welcome to Kanti.") do _chunk
            abort_calls[] += 1
            return false
        end
    catch e
        got_abort = (e isa KantiError && e.code == -5)
    end
    @assert got_abort && abort_calls[] == 1

    sentences = readlines(sent_path)
    expected = readlines(exp_path)
    @assert length(sentences) == 50 && length(expected) == 50

    for i in 1:50
        line = sentences[i]
        parts = split(expected[i])
        idx = parse(Int, parts[1])
        exp_n = parse(Int, parts[2])
        exp_h = parse(UInt32, parts[3])

        pcm = say(line)
        @assert length(pcm) == exp_n && fnv1a_pcm(pcm) == exp_h "say mismatch line $idx"

        sh = Ref(UInt32(2166136261))
        sn = stream(line) do chunk
            sh[] = fnv1a_pcm(chunk, sh[])
            return true
        end
        @assert sn == exp_n && sh[] == exp_h "stream mismatch line $idx"

        w = wav(line)
        @assert length(w) == 44 + exp_n * 2 && w[1:4] == Vector{UInt8}("RIFF") && fnv1a_bytes(@view w[45:end]) == exp_h "wav mismatch line $idx"
    end

    println("kanti-julia: 50 of 50 sentences match sample for sample (libkanti ", KantiTts.version(), ")")
end

main(ARGS)
