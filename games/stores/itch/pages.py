"""The texts of the itch.io pages. build.py turns them into one folder per page."""
from html import escape

LINK = "https://kantiai.com/{}?utm_source=itch&utm_medium=listing"

# folder: title, address, short text, tags, cover heading, bubble, code for the mouth, body
PAGES = {
"voice-line-baker": dict(bg="#d9f5b4", line="Captain, the light is out.", title="Voice Line Baker", short="Paste your game script, download one WAV per line with a mouth track.",
    tags="text-to-speech, voice-acting, dialogue, audio, lip-sync, sound-effects, game-development, npc, godot, unity",
    cover="Paste a script. Download the voices.", mouth='"mouth": [0, 41, 128, 201, 176, 62, 0]\n// one level from 0 to 255 for every 40 ms',
    body="""<p><strong>Your characters can talk this evening.</strong> Paste the script, press one button, and download a ZIP with one WAV per line.</p>
<h2>What is in the ZIP</h2>
<ul><li>One WAV per line, numbered and named by character: <code>kt_0001_Mira.wav</code></li>
<li>The same loudness on every line</li>
<li>A mouth track: a level from 0 to 255 for every 40 ms, so the mouth can move with the voice</li>
<li>Ready players for Roblox (Luau) and Fortnite islands (Verse)</li></ul>
<h2>How to write the script</h2>
<p>One line per row, with the name first:</p>
<pre><code>Mira: Captain, the light is out.
Theo: Take the north path.</code></pre>
<p>Or drop a CSV file with the columns <code>character,text</code>. Change a line, bake again, and the names stay the same.</p>
<p>The files work in Godot, Unity, Unreal, GameMaker, RPG Maker, Ren'Py and any other engine that plays WAV. Use them in free and commercial games.</p>
<p>It runs in this page and nothing is uploaded, so an unreleased story stays with you. There is one English voice, and all characters share it.</p>"""),
"rpgmaker": dict(bg="#cfe0ff", line="Welcome aboard, Harold.", title="Kanti Tiny for RPG Maker MZ", short="Turn on one plugin and every Show Text message is spoken.",
    tags="rpg-maker, rpg-maker-mz, plugin, text-to-speech, dialogue, voice-acting, npc, audio, visual-novel, lip-sync",
    cover="Every message in your RPG, spoken", mouth="Mouth variable: 5\n// variable 5 runs from 0 (shut) to 100 (wide open)",
    live='''Show Text: You found \\V[7] gold keys,\n\\N[1]!\n// spoken with the number and the name''',
    body="""<p><strong>Turn on one plugin and every Show Text message has a voice.</strong> Nothing to record, no API key, no cost per line. Type a line above and listen.</p>
<h2>Start</h2>
<ol><li>Unpack the download and copy <code>KantiTiny.js</code> into <code>js/plugins</code> of your project.</li>
<li>In RPG Maker MZ, open <strong>Tools, Plugin Manager</strong>, choose <strong>KantiTiny</strong> and set it to <strong>ON</strong>.</li>
<li>Start a playtest and talk to somebody.</li></ol>
<h2>What it does</h2>
<ul><li>Names, variables and numbers are spoken: <code>\\N[1]</code> becomes Harold</li>
<li>Codes for colours, icons and waits are left out, and a message of only dots stays silent</li>
<li>Choose which speakers have a voice, by the name in the Name box</li>
<li>A game variable follows the voice from 0 to 100, to switch face pictures</li>
<li>Plugin commands <strong>Speak</strong> and <strong>Stop speaking</strong> for lines without a window</li></ul>
<p>It works offline on the player's device. One English voice. Free for commercial games.</p>"""),
"renpy": dict(bg="#e3d5ff", line="I waited for you all night.", title="Kanti Tiny for Ren'Py", short="Voice your whole visual novel with one line of code.",
    tags="renpy, visual-novel, text-to-speech, voice-acting, dialogue, plugin, otome, audio, lip-sync, python",
    cover="Voice your whole visual novel with one line", mouth='image eileen mouth = <b>kanti.Mouth</b>(\n  "shut.png", "half.png", "open.png",\n  who="eileen")',
    live='''define config.all_character_callbacks\n    = [ <b>kanti.talks</b> ]\n\nguide "You found [keys] gold keys, [name]!"''',
    body="""<p><strong>One line in script.rpy, and every character speaks every line.</strong> Nothing to record, no API key, no cost per line. Type a line above and listen.</p>
<pre><code>define config.all_character_callbacks = [ kanti.talks ]</code></pre>
<h2>Start</h2>
<ol><li>Unpack the download and copy the folder <code>kanti</code> into the folder <code>game</code> of your project.</li>
<li>Add the line above to <code>script.rpy</code>.</li>
<li>Launch the project.</li></ol>
<p>Use it as a finished voice, or while you write: hear every scene before you hire actors.</p>
<h2>What it does</h2>
<ul><li>Give the voice to one character only: <code>Character("Eileen", callback=kanti.talks)</code></li>
<li>Move the mouth with your own pictures</li>
<li>The player's Voice volume counts, skipping is silent, and auto mode can wait for the voice</li></ul>
<p>For Ren'Py 8 on Windows, macOS and Linux. On phones and on the web the game runs and stays silent. One English voice. Free for commercial games.</p>"""),
"godot": dict(bg="#bfe3f7", line="The ferry leaves at six.", title="Kanti Tiny for Godot", short="Add one node, call speak, and your NPC talks. Offline.",
    tags="godot, addon, text-to-speech, npc, dialogue, voice-acting, audio, lip-sync, gdscript, accessibility",
    cover="Your Godot NPC can talk", mouth="voice.<b>loudness</b>.connect(func(v):\n  $Mouth.scale.y = 1.0 + v * 4)",
    live='''voice.<b>speak</b>("You found %d gold keys, %s!"\n  % [keys, player_name])''',
    body="""<p><strong>Add one node, call <code>speak</code>, and your NPC talks.</strong> The voice runs on the player's computer: no server, no API key, no cost per line. Type a line above and listen.</p>
<pre><code>func _ready():
	var voice = KantiSay.new()
	add_child(voice)
	voice.loudness.connect(func(v): $Mouth.scale.y = 1.0 + v * 4)
	voice.speak("The ferry leaves at six.")</code></pre>
<h2>Start</h2>
<ol><li>Unpack the download and copy <code>addons/kanti</code> into your project. Let Godot import it.</li>
<li>Open <code>example/Npc.tscn</code> for a character that already talks.</li></ol>
<h2>What it does</h2>
<ul><li>Says any line while the game runs: names, scores, player input</li>
<li>A <code>loudness</code> signal moves the mouth</li>
<li>The sound goes through a normal AudioStreamPlayer, so your buses and effects work</li>
<li>Speech is made on a worker thread</li></ul>
<p>Godot 4.4 or later, on Windows, Linux and macOS. One English voice. Free for commercial games.</p>"""),
"gamemaker": dict(bg="#c9f2dd", line="You found three gold keys!", title="Kanti Tiny for GameMaker", short="kt_speak(\"Hello, captain.\") and he says it. For HTML5 games.",
    tags="gamemaker, extension, gml, text-to-speech, html5, npc, dialogue, voice-acting, audio, lip-sync",
    cover="Your GameMaker characters can talk", mouth="// Step\nimage_yscale = 0.1 + <b>kt_loudness</b>();",
    live='''<b>kt_speak</b>("You found " + string(keys)\n  + " gold keys, " + player_name + "!");''',
    body="""<p><strong>One function, and your character says the line.</strong> The voice is made in the player's browser: no recordings, no server, no API key. Type a line above and listen.</p>
<pre><code>// Global Left Pressed
kt_speak("The ferry leaves at six.");

// Step
image_yscale = 0.1 + kt_loudness();</code></pre>
<h2>Start</h2>
<ol><li>Unpack the download.</li>
<li>In GameMaker, right-click the Asset Browser, choose <strong>Add Existing</strong> and pick <code>KantiTiny.yy</code>.</li>
<li>Set the target to <strong>HTML5</strong>, which is the target for games on itch.io.</li></ol>
<p>Also in the box: <code>kt_stop</code>, <code>kt_speaking</code>, <code>kt_volume</code> and <code>kt_last_error</code>.</p>
<p>For Windows, macOS and consoles, turn your lines into WAV files with our free Voice Line Baker. One English voice. Free for commercial games.</p>"""),
"love": dict(bg="#ffd0df", line="Welcome aboard. The sea is calm.", title="Kanti Tiny for LÖVE", short="Copy one folder, call speak, and your LÖVE character talks.",
    tags="love2d, lua, library, text-to-speech, npc, dialogue, voice-acting, audio, lip-sync, game-development",
    cover="Your LÖVE characters can talk", mouth='love.graphics.rectangle("fill",\n  360, 310, 80, 5 + 50 * captain.<b>loudness</b>)',
    live='''captain:<b>speak</b>("You found " .. keys\n  .. " gold keys, " .. name .. "!")''',
    body="""<p><strong>Copy one folder, call <code>captain:speak(...)</code>, and he says it.</strong> The voice is made on the player's computer: no recordings, no server, no API key. Type a line above and listen.</p>
<pre><code>local kanti = require("kanti")
local captain = kanti.newVoice()

function love.load()
    captain:speak("The ferry leaves at six.")
end

function love.update()
    kanti.update()
end</code></pre>
<h2>What it does</h2>
<ul><li>Says any line while the game runs: names, scores, player input</li>
<li><code>captain.loudness</code> runs from 0 to 1 for the mouth</li>
<li><code>captain.pitch</code> makes a mouse or a giant</li>
<li>Works on its own thread, from a folder and from a <code>.love</code> file</li></ul>
<p>LÖVE 11 on Windows, macOS and Linux (64-bit). One English voice. Free for commercial games.</p>"""),
"unity": dict(bg="#e4e4ea", line="Welcome back, captain.", title="Kanti Tiny for Unity", short="Add one component and your Unity character says any line. Offline.",
    tags="unity, unity-package, text-to-speech, npc, dialogue, voice-acting, audio, lip-sync, csharp, accessibility",
    cover="Your Unity characters can talk", mouth="Add <b>Kanti Mouth</b> to the mouth or jaw.\nIt opens with the sound.",
    live='''await voice.<b>Speak</b>(\n  $"You found {keys} gold keys, {name}!");''',
    body="""<p><strong>Add one component to a character, and it says any line you type.</strong> The voice is made on the player's device: no server, no API key, no cost per line. Type a line above and listen.</p>
<pre><code>async void Start() {
    await GetComponent&lt;KantiTiny.KantiSay&gt;().Speak("Welcome back, captain.");
}</code></pre>
<h2>Start</h2>
<ol><li>Unpack the download and import <code>kanti-tts.unitypackage</code> into Unity 6.</li>
<li>Open <code>Demo/KantiTinyDemo</code> and press Play.</li>
<li>For your own character, add <strong>Kanti Say</strong> to it and <strong>Kanti Mouth</strong> to its mouth.</li></ol>
<h2>What it does</h2>
<ul><li>Says any line while the game runs: names, scores, player input</li>
<li>Plays through a normal AudioSource, so 3D position, mixer groups and pitch work</li>
<li>Windows, macOS, Linux, Android, iOS and WebGL</li></ul>
<p>One English voice. Free for commercial games.</p>"""),
}
