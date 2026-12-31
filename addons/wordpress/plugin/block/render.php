<?php
/**
 * The player shown to visitors.
 *
 * @package KantiListenBlock
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

$kanti_listen_label = isset( $attributes['label'] ) ? trim( $attributes['label'] ) : '';
if ( '' === $kanti_listen_label ) {
	$kanti_listen_label = __( 'Listen to this post', 'kanti-listen-block' );
}
$kanti_listen_selector = isset( $attributes['selector'] ) ? $attributes['selector'] : 'article, .entry-content, main';
$kanti_listen_file     = dirname( __DIR__ ) . '/kanti-listen-block.php';
$kanti_listen_data     = array(
	'wasm'     => add_query_arg( 'ver', KANTI_LISTEN_BLOCK_VERSION, plugins_url( 'wasm/kanti.wasm', $kanti_listen_file ) ),
	'worker'   => add_query_arg( 'ver', KANTI_LISTEN_BLOCK_VERSION, plugins_url( 'block/worker.js', $kanti_listen_file ) ),
	'selector' => $kanti_listen_selector,
	'pause'    => __( 'Pause', 'kanti-listen-block' ),
	'resume'   => __( 'Continue', 'kanti-listen-block' ),
	'loading'  => __( 'Getting the voice ready', 'kanti-listen-block' ),
	'playing'  => __( 'Reading', 'kanti-listen-block' ),
	'paused'   => __( 'Paused', 'kanti-listen-block' ),
	'finished' => __( 'Finished', 'kanti-listen-block' ),
	'ready'    => '',
	'empty'    => __( 'There is no text to read here.', 'kanti-listen-block' ),
	'failed'   => __( 'The voice could not start in this browser.', 'kanti-listen-block' ),
);
?>
<div <?php echo get_block_wrapper_attributes( array( 'class' => 'kanti-listen-player' ) ); // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped ?>
<?php foreach ( $kanti_listen_data as $kanti_listen_key => $kanti_listen_value ) : ?>
	data-kanti-<?php echo esc_attr( $kanti_listen_key ); ?>="<?php echo esc_attr( $kanti_listen_value ); ?>"
<?php endforeach; ?>
>
	<button type="button" class="kanti-listen-btn" data-kanti-play><?php echo esc_html( $kanti_listen_label ); ?></button>
	<button type="button" class="kanti-listen-btn kanti-listen-stop" data-kanti-stop hidden><?php esc_html_e( 'Stop', 'kanti-listen-block' ); ?></button>
	<span class="kanti-listen-status" data-kanti-status role="status"></span>
</div>
