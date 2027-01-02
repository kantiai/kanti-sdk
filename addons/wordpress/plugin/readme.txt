=== Kanti Tiny Listen Block ===
Contributors: kantiai
Tags: text to speech, tts, audio, accessibility, voice
Requires at least: 6.4
Tested up to: 7.2
Stable tag: 1.1.0
Requires PHP: 7.4
License: GPL-3.0-or-later
License URI: https://www.gnu.org/licenses/gpl-3.0.html

A "Listen to this post" button with an English voice that runs in your visitor's browser. 254 KB, no API key, no monthly fee.

== Description ==

Let visitors listen to your posts. Add one block, and a button reads the post aloud.

[Hear the voice](https://kantiai.com/?utm_source=wordpress&utm_medium=listing) before you install it: type a sentence and listen.

**Why this one**

* The voice and its engine are 254 KB together. They are inside the plugin and load only when a visitor presses the button.
* The speech is made in the visitor's browser. Your server does no work and stores no audio files.
* There is no account, no API key, no word limit and no monthly fee.
* The text of your posts is sent to nobody. The plugin contacts no outside service.
* The first words start after a short piece is ready, however long the post is.
* Visitors can pause, continue and stop. The button works with a keyboard, and its state is told to screen readers.

**Quick start**

1. Install and activate the plugin.
2. Open a post and add the block **Listen to this post (Kanti Tiny)**.
3. Publish, and press the button.

Menus, footers, forms and code are left out, so visitors hear only the post. English only.

Would you like a voice of your own? See [Kanti voices for products](https://kantiai.com/for-products/).

== Installation ==

1. In WordPress Admin, open Plugins, then Add New, and search for "Kanti Tiny". Or upload the ZIP file there.
2. Activate the plugin.
3. Add the block **Listen to this post (Kanti Tiny)** to a post, a page or a template.

== Frequently Asked Questions ==

= Does it cost anything? =

No. The voice is free, for business sites too.

= Does it send my text anywhere? =

No. The voice is a file on your own site, and the speech is made in the browser.

= Which languages does it speak? =

English, with one voice.

= Can I put it on every post at once? =

Yes. In a block theme, add the block to the Single Posts template in the Site Editor.

= Which browsers does it need? =

A current version of Chrome, Edge, Firefox or Safari. It uses WebAssembly and Web Audio.

= Where is the source code of the .wasm file? =

At https://github.com/kantiai/kanti-sdk in the folders `addons/engine` and `addons/core/wasm`. Run `addons/core/wasm/build.sh` to build it. The engine is Apache-2.0, which fits GPL version 3.

== Screenshots ==

1. The button on a post while it is reading.

== Changelog ==

= 1.1.0 =
* The voice is made several times faster. It sounds the same.
* Dates, times, fractions, prices and units are read as people say them.

= 1.0.2 =
* "Dr. Lee" and "St. Mary" are read in one breath.

= 1.0.1 =
* First version in the WordPress plugin directory.
* Long posts start to play right away.
* Pause and continue.
