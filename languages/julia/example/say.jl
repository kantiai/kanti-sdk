pushfirst!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))
using KantiTts

text = length(ARGS) >= 1 ? ARGS[1] : "Your coffee is ready."
out = length(ARGS) >= 2 ? ARGS[2] : "kanti.wav"
wav_to_file(text, out)
println("Wrote ", out, " (kanti ", KantiTts.version(), ", ", SAMPLE_RATE, " Hz)")
