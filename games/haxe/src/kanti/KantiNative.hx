package kanti;

#if cpp
// The voice engine is plain C. hxcpp compiles it with your game, so nothing has to be installed.
@:buildXml('
<files id="haxe">
	<compilerflag value="-I${haxelib:kanti-tts}/engine"/>
</files>
<files id="kanti-tts">
	<compilerflag value="-I${haxelib:kanti-tts}/engine"/>
	<compilerflag value="-DKT_WEIGHTS=&lt;kt_weights.h&gt;"/>
	<compilerflag value="-O3" unless="MSVC_VER"/>
	<compilerflag value="-ffp-contract=off" unless="MSVC_VER"/>
	<compilerflag value="/fp:precise" if="MSVC_VER"/>
	<file name="${haxelib:kanti-tts}/engine/kt.c"/>
	<file name="${haxelib:kanti-tts}/engine/g2p.c"/>
	<file name="${haxelib:kanti-tts}/engine/voice.c"/>
</files>
<target id="haxe">
	<files id="kanti-tts"/>
</target>
')
@:cppFileCode('
#include <string>
#include <vector>
extern "C" int voice_render(const char *text, unsigned int seed, void (*sink)(const short *, int, void *), void *user);
static void kanti_collect(const short *samples, int n, void *user) {
	std::vector<unsigned char> *all = (std::vector<unsigned char> *)user;
	const unsigned char *bytes = (const unsigned char *)samples;
	all->insert(all->end(), bytes, bytes + 2 * n);
}
')
class KantiNative {
	@:functionCode('
		std::string line(text.utf8_str());
		std::vector<unsigned char> all;
		::hx::EnterGCFreeZone();
		int status = voice_render(line.c_str(), (unsigned int)seed, kanti_collect, &all);
		::hx::ExitGCFreeZone();
		if (status || all.empty()) return false;
		out->__SetSize((int)all.size());
		memcpy(&out[0], &all[0], all.size());
		return true;
	')
	public static function render(text:String, seed:Int, out:haxe.io.BytesData):Bool
		return false;
}
#end
