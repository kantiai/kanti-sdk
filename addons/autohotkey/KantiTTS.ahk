; Kanti Tiny Offline Text to Speech for AutoHotkey v2
; Hotkeys:
;   Ctrl+Alt+S : Speak currently selected text in any Windows application
;   Ctrl+Alt+X : Stop playback immediately

#Requires AutoHotkey v2.0
#SingleInstance Force

global KANTI_DLL := A_ScriptDir . "\kanti.dll"
global KANTI_HMOD := DllCall("LoadLibrary", "Str", KANTI_DLL, "Ptr")
if (!KANTI_HMOD) {
    MsgBox("Kanti Tiny: could not load " . KANTI_DLL . "`nPlace the 64-bit Windows kanti.dll next to KantiTTS.ahk.", "Kanti Tiny", "Icon!")
    ExitApp(1)
}
DllCall(KANTI_DLL . "\kanti_init", "Cdecl")
global KANTI_SEED := 0x5EED1234
global KANTI_RATE := 24000
global KANTI_TMP_WAV := A_Temp . "\kanti-ahk.wav"

KantiSayWavFile(text, outPath, seed := 0x5EED1234) {
    cleaned := Trim(text)
    if (cleaned = "") {
        throw ValueError("KantiEmptyTextError: text to speak must not be empty.")
    }
    textBuf := Buffer(StrPut(cleaned, "UTF-8"))
    StrPut(cleaned, textBuf, "UTF-8")
    pathBuf := Buffer(StrPut(outPath, "UTF-8"))
    StrPut(outPath, pathBuf, "UTF-8")
    samples := DllCall(KANTI_DLL . "\kanti_say_wav_file", "Ptr", textBuf, "UInt", seed, "Ptr", pathBuf, "Cdecl Int")
    if (samples <= 0) {
        throw Error("KantiSynthesisError: synthesis failed (" . samples . ")")
    }
    return samples
}

KantiSpeak(text, seed := 0x5EED1234) {
    KantiStop()
    KantiSayWavFile(text, KANTI_TMP_WAV, seed)
    DllCall("winmm\PlaySoundW", "Str", KANTI_TMP_WAV, "Ptr", 0, "UInt", 0x00020001) ; SND_FILENAME | SND_ASYNC
}

KantiStop() {
    DllCall("winmm\PlaySoundW", "Ptr", 0, "Ptr", 0, "UInt", 0)
}

^!s:: {
    savedClip := ClipboardAll()
    A_Clipboard := ""
    Send("^c")
    if ClipWait(0.5) {
        text := A_Clipboard
        A_Clipboard := savedClip
        try {
            KantiSpeak(text, KANTI_SEED)
        } catch as err {
            ToolTip("Kanti Tiny: " . err.Message)
            SetTimer(() => ToolTip(), -2500)
        }
    } else {
        A_Clipboard := savedClip
    }
}

^!x:: {
    KantiStop()
}
