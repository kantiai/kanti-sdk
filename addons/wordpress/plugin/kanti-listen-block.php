<?php
/**
 * Plugin Name:       Kanti Tiny Listen Block
 * Plugin URI:        https://github.com/kantiai/kanti-sdk/tree/main/addons/wordpress
 * Description:       English text to speech in 254 KB, engine included. Adds a "Listen to this post" button. The voice runs in the visitor's browser, so there is no server work and no API key.
 * Version:           1.0.2
 * Requires at least: 6.4
 * Requires PHP:      7.4
 * Author:            Kanti AI
 * Author URI:        https://kantiai.com
 * License:           GPL-3.0-or-later
 * License URI:       https://www.gnu.org/licenses/gpl-3.0.html
 * Text Domain:       kanti-listen-block
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

define( 'KANTI_LISTEN_BLOCK_VERSION', '1.0.2' );

/**
 * Register the block.
 */
function kanti_listen_block_register() {
	register_block_type( __DIR__ . '/block' );
}
add_action( 'init', 'kanti_listen_block_register' );
