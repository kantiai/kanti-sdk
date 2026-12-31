package com.kantiai.jetbrains

import com.intellij.openapi.options.BoundConfigurable
import com.intellij.openapi.ui.DialogPanel
import com.intellij.ui.dsl.builder.bindIntText
import com.intellij.ui.dsl.builder.bindSelected
import com.intellij.ui.dsl.builder.panel

/** Settings > Tools > Kanti Tiny. */
class KantiSettingsPage : BoundConfigurable("Kanti Tiny") {
    override fun createPanel(): DialogPanel {
        val state = KantiSettings.getInstance().state
        return panel {
            row { checkBox("Say when a run, a build or a test is done").bindSelected(state::announceRuns) }
            row("Only when it took at least") {
                intTextField(0..3600).bindIntText(state::minDurationSeconds)
                label("seconds")
            }
        }
    }
}
