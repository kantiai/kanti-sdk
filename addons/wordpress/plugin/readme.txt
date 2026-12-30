=== Kanti Tiny Listen Block ===
Contributors: kantiai
Tags: text-to-speech, audio, accessibility, gutenberg, offline
Requires at least: 6.4
Tested up to: 6.8
Stable tag: 1.0.1
Requires PHP: 7.4
License: GPL-3.0-or-later
License URI: https://www.gnu.org/licenses/gpl-3.0.html

Adds a "Listen to this post" block that speaks the post in the visitor's browser with WebAssembly.

== Description ==

Insert the "Listen to this post (Kanti Tiny)" block into any WordPress post or page. Visitors can listen to your article. The speech is made in their browser, so your server stores no audio files and needs no API key.

== Installation ==

1. Upload the `kanti-listen-block` folder to `/wp-content/plugins/` or upload `kanti-listen-block-1.0.1.zip` in WordPress Admin > Plugins > Add New.
2. Activate the plugin and add the "Listen to this post (Kanti Tiny)" block in the editor.

== Changelog ==

= 1.0.1 =
* Kanti Tiny 1.0.1: every line now ends in silence, version numbers such as 1.2.3 are read digit by digit, and accented letters are read as letters.

= 1.0.0 =
* Initial release with 24 kHz Kanti Tiny WebAssembly worker.
