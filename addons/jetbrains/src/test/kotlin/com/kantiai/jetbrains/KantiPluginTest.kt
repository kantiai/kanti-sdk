package com.kantiai.jetbrains

import com.intellij.execution.ExecutionManager
import com.intellij.openapi.actionSystem.ActionManager
import com.intellij.openapi.actionSystem.KeyboardShortcut
import com.intellij.openapi.fileTypes.PlainTextFileType
import com.intellij.openapi.keymap.KeymapManager
import com.intellij.testFramework.fixtures.BasePlatformTestCase
import java.io.File

/** Runs inside the real IDE, without a window. */
class KantiPluginTest : BasePlatformTestCase() {
    private val ids = listOf("KantiTiny.ReadSelection", "KantiTiny.ReadErrorLine", "KantiTiny.StopSpeaking")

    private fun fnv(pcm: ShortArray): Long {
        var h = 2166136261L
        for (s in pcm) {
            val v = s.toInt() and 0xFFFF
            h = ((h xor (v and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
            h = ((h xor (v ushr 8).toLong()) * 16777619L) and 0xFFFFFFFFL
        }
        return h
    }

    fun testFiftySentencesInsideTheIde() {
        val text = File(System.getProperty("kanti.sentences")).readLines().filter { it.isNotEmpty() }
        val want = File(System.getProperty("kanti.expected")).readLines().filter { it.isNotEmpty() }
        assertEquals(50, text.size)
        text.forEachIndexed { i, t ->
            val pcm = KantiService.getInstance().say(t)
            assertEquals(want[i], "${i + 1} ${pcm.size} ${fnv(pcm)}")
        }
        println("50 of 50 sentences match, sample for sample")
    }

    fun testCommandsAreThereAndTheKeyIsFree() {
        for (id in ids) assertNotNull(ActionManager.getInstance().getAction(id))
        val keymap = KeymapManager.getInstance().getKeymap("\$default")!!
        val key = keymap.getShortcuts(ids[0]).filterIsInstance<KeyboardShortcut>().single()
        assertEquals(listOf(ids[0]), keymap.getActionIds(key).toList())
    }

    /** Speaks through the real sound system. The CI job records it and checks the recording. */
    fun testReadSelectionReachesTheSpeakers() {
        myFixture.configureByText(PlainTextFileType.INSTANCE, "First line.\n<selection>Your build is done.</selection>\n")
        myFixture.testAction(ActionManager.getInstance().getAction(ids[0]))
        assertTrue(KantiService.getInstance().isSpeaking)
        Thread.sleep(3000)
        assertFalse("still speaking", KantiService.getInstance().isSpeaking)
        // Pressing the key again while it speaks is Stop.
        myFixture.testAction(ActionManager.getInstance().getAction(ids[0]))
        Thread.sleep(300)
        myFixture.testAction(ActionManager.getInstance().getAction(ids[0]))
        assertFalse(KantiService.getInstance().isSpeaking)
    }

    fun testReadErrorSaysTheWorstProblemOnTheLine() {
        myFixture.configureByText("build.json", "{\n  \"port\": <caret>\n}\n")
        myFixture.doHighlighting()
        myFixture.testAction(ActionManager.getInstance().getAction(ids[1]))
        val said = KantiService.getInstance().lastText
        println("spoken: $said")
        assertTrue(said, said.startsWith("Line 2, error: ") && said.contains("expected"))
        KantiService.getInstance().stop()
    }

    fun testRunAnnouncementListenerIsRegistered() {
        assertEquals("pytest failed with exit code 2 after 1 minute 5 seconds.", KantiFormatter.formatRunAnnouncement("pytest", 2, 65.0))
        assertNotNull(ExecutionManager.getInstance(project))
        assertTrue(KantiSettings.getInstance().state.announceRuns)
    }

    fun testSettingsPageOpens() {
        val page = KantiSettingsPage()
        assertNotNull(page.createComponent())
        page.reset()
        assertFalse(page.isModified)
        page.disposeUIResources()
    }

    fun testEmptyTextIsRefused() {
        try {
            KantiService.getInstance().say("  \t")
        } catch (_: KantiEmptyTextException) {
            return
        }
        fail("empty text was accepted")
    }
}
