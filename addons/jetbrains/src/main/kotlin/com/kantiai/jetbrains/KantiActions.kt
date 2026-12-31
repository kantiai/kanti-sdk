package com.kantiai.jetbrains

import com.intellij.codeInsight.daemon.impl.HighlightInfo
import com.intellij.execution.ExecutionListener
import com.intellij.execution.process.ProcessHandler
import com.intellij.execution.runners.ExecutionEnvironment
import com.intellij.openapi.actionSystem.ActionUpdateThread
import com.intellij.openapi.actionSystem.AnAction
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.actionSystem.CommonDataKeys
import com.intellij.openapi.editor.impl.DocumentMarkupModel
import com.intellij.openapi.util.TextRange
import java.util.concurrent.ConcurrentHashMap

class ReadSelectionAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun update(e: AnActionEvent) {
        e.presentation.isEnabled = e.getData(CommonDataKeys.EDITOR) != null
    }

    override fun actionPerformed(e: AnActionEvent) {
        val editor = e.getData(CommonDataKeys.EDITOR) ?: return
        if (KantiService.getInstance().isSpeaking) {
            KantiService.getInstance().stop()
            return
        }
        val selected = editor.selectionModel.selectedText
        val text = if (!selected.isNullOrBlank()) {
            selected
        } else {
            val doc = editor.document
            val line = doc.getLineNumber(editor.caretModel.offset)
            doc.getText(TextRange(doc.getLineStartOffset(line), doc.getLineEndOffset(line)))
        }
        if (text.isNotBlank()) {
            KantiService.getInstance().speak(text)
        }
    }
}

class ReadErrorLineAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun update(e: AnActionEvent) {
        e.presentation.isEnabled = e.getData(CommonDataKeys.EDITOR) != null
    }

    override fun actionPerformed(e: AnActionEvent) {
        val editor = e.getData(CommonDataKeys.EDITOR) ?: return
        val project = e.project ?: return
        val doc = editor.document
        val caretLine = doc.getLineNumber(editor.caretModel.offset)
        val lineStart = doc.getLineStartOffset(caretLine)
        val lineEnd = doc.getLineEndOffset(caretLine)
        val worst = DocumentMarkupModel.forDocument(doc, project, false)?.allHighlighters.orEmpty()
            .filter { it.isValid && it.startOffset <= lineEnd && it.endOffset >= lineStart }
            .mapNotNull { HighlightInfo.fromRangeHighlighter(it) }
            .filter { !it.description.isNullOrBlank() }
            .maxByOrNull { it.severity }
        val spoken = if (worst != null) {
            KantiFormatter.formatErrorLine(caretLine + 1, worst.severity.name, worst.description)
        } else {
            "No error on line ${caretLine + 1}."
        }
        KantiService.getInstance().speak(spoken)
    }
}

class StopSpeakingAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun actionPerformed(e: AnActionEvent) {
        KantiService.getInstance().stop()
    }
}

class KantiExecutionListener : ExecutionListener {
    private val starts = ConcurrentHashMap<ProcessHandler, Long>()

    override fun processStarted(executorId: String, env: ExecutionEnvironment, handler: ProcessHandler) {
        starts[handler] = System.currentTimeMillis()
    }

    override fun processTerminated(executorId: String, env: ExecutionEnvironment, handler: ProcessHandler, exitCode: Int) {
        val startedAt = starts.remove(handler) ?: return
        val settings = KantiSettings.getInstance().state
        if (!settings.announceRuns) return
        val elapsedSec = (System.currentTimeMillis() - startedAt) / 1000.0
        if (elapsedSec < settings.minDurationSeconds) return
        val msg = KantiFormatter.formatRunAnnouncement(env.runProfile.name, exitCode, elapsedSec)
        KantiService.getInstance().speak(msg)
    }
}
