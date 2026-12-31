package kanti;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;

/** Puts the browser voice into the JavaScript output. Runs from extraParams.hxml. **/
class Web {
	public static function include()
		if (Context.defined("js")) Compiler.includeFile("kanti/kanti-web.js", Top);
}
#end
