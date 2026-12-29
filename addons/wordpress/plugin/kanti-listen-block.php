<?php
/**
 * Plugin Name:       Kanti Tiny Listen Block
 * Plugin URI:        https://kantiai.com
 * Description:       English text to speech in 254 KB, engine included. Adds a "Listen to this post" block that synthesizes audio directly in the visitor's browser with WebAssembly.
 * Version:           1.0.0
 * Requires at least: 6.4
 * Requires PHP:      7.4
 * Author:            Kanti AI
 * License:           GPL-3.0-or-later
 * License URI:       https://www.gnu.org/licenses/gpl-3.0.html
 * Text Domain:       kanti-listen-block
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

function kanti_listen_block_register() {
	register_block_type( __DIR__ . '/block' );
}
add_action( 'init', 'kanti_listen_block_register' );
