package com.kantiai.tts

/**
 * Typed exception thrown by Kanti Tiny on invalid input, synthesis failure, or audio failure.
 */
class KantiException(
    val code: ErrorCode,
    message: String,
    cause: Throwable? = null
) : RuntimeException(message, cause) {
    enum class ErrorCode {
        EMPTY_TEXT,
        SYNTHESIS_FAILED,
        AUDIO_ERROR
    }
}
