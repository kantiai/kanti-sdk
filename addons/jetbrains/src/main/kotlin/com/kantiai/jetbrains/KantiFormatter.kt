package com.kantiai.jetbrains

import kotlin.math.max
import kotlin.math.roundToInt

object KantiFormatter {
    fun formatDuration(seconds: Double): String {
        val s = max(1, seconds.roundToInt())
        if (s < 60) return if (s == 1) "1 second" else "$s seconds"
        val m = s / 60
        val rem = s % 60
        val mPart = if (m == 1) "1 minute" else "$m minutes"
        if (rem == 0) return mPart
        val sPart = if (rem == 1) "1 second" else "$rem seconds"
        return "$mPart $sPart"
    }

    fun formatRunAnnouncement(name: String?, exitCode: Int, durationSeconds: Double): String {
        val clean = (name ?: "Run")
            .replace(Regex("[_:/-]+"), " ")
            .replace(Regex("\\s+"), " ")
            .trim()
            .ifEmpty { "Run" }
        val dur = formatDuration(durationSeconds)
        return if (exitCode == 0) {
            "$clean finished in $dur."
        } else {
            "$clean failed with exit code $exitCode after $dur."
        }
    }

    fun formatErrorLine(lineNumberOneBased: Int, severity: String, message: String): String {
        val cleaned = message.replace(Regex("\\s+"), " ").trim()
        val sev = severity.lowercase().ifEmpty { "error" }
        return if (cleaned.isEmpty()) {
            "$sev on line $lineNumberOneBased."
        } else {
            "Line $lineNumberOneBased, $sev: $cleaned"
        }
    }
}
