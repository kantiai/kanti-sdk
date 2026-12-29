<?php
if ( ! defined( 'ABSPATH' ) ) {
	exit;
}
$label    = isset( $attributes['label'] ) ? $attributes['label'] : 'Listen to this post';
$selector = isset( $attributes['selector'] ) ? $attributes['selector'] : 'article, .entry-content, main';
$plugin_file = dirname( __DIR__ ) . '/kanti-listen-block.php';
$wasm_url   = plugins_url( 'wasm/kanti.wasm', $plugin_file );
$worker_url = plugins_url( 'block/worker.js', $plugin_file );
?>
<div <?php echo get_block_wrapper_attributes( array( 'class' => 'kanti-listen-player' ) ); ?>
     data-kanti-wasm="<?php echo esc_url( $wasm_url ); ?>"
     data-kanti-worker="<?php echo esc_url( $worker_url ); ?>"
     data-kanti-selector="<?php echo esc_attr( $selector ); ?>">
  <button type="button" class="kanti-listen-btn" data-kanti-play><?php echo esc_html( $label ); ?></button>
  <button type="button" class="kanti-listen-btn kanti-listen-stop" data-kanti-stop hidden>Stop</button>
  <span class="kanti-listen-status" data-kanti-status>Offline voice, runs in your browser</span>
</div>
