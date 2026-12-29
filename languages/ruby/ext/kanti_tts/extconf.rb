require "mkmf"

ext_dir = __dir__
repo_root = File.expand_path("../../..", ext_dir)

# Locate shared C sources (packaged inside ext/vendor during gem build, or in repo root)
c_src_dir = File.exist?(File.join(ext_dir, "vendor/kanti_lib.c")) ? File.join(ext_dir, "vendor") : File.join(repo_root, "c/src")
c_inc_dir = File.exist?(File.join(ext_dir, "vendor/kanti.h")) ? File.join(ext_dir, "vendor") : File.join(repo_root, "c/include")
engine_dir = File.exist?(File.join(ext_dir, "vendor/kt.c")) ? File.join(ext_dir, "vendor") : File.join(repo_root, "engine")

$INCFLAGS << " -I#{c_inc_dir} -I#{engine_dir}"
$CFLAGS << ' -O3 -std=c99 -ffp-contract=off -DKT_WEIGHTS=\"kt_weights.h\"'
$LDFLAGS << " -lm -lpthread"

# Add external C sources via VPATH
$VPATH << c_src_dir << engine_dir
$srcs = %w[kanti_tts.c kanti_lib.c kt.c g2p.c]

create_makefile("kanti_tts/kanti_tts_native")
