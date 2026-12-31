"""Kanti Voice for Flow Launcher. Flow starts this file for every key you press, with one JSON message, and prints go back to it."""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SPEAKING = os.path.join(tempfile.gettempdir(), "kanti-flow.pid")


def clipboard():
    """The text on the clipboard. Asked for only when you choose to read it."""
    import ctypes
    from ctypes import wintypes as w

    user, kernel = ctypes.WinDLL("user32"), ctypes.WinDLL("kernel32")
    user.GetClipboardData.restype, kernel.GlobalLock.restype = w.HANDLE, ctypes.c_void_p
    kernel.GlobalLock.argtypes = kernel.GlobalUnlock.argtypes = [w.HANDLE]
    if not user.OpenClipboard(None):
        return ""
    try:
        data = user.GetClipboardData(13)  # CF_UNICODETEXT
        at = data and kernel.GlobalLock(data)
        if not at:
            return ""
        try:
            return ctypes.wstring_at(at)
        finally:
            kernel.GlobalUnlock(data)
    finally:
        user.CloseClipboard()


def result(title, subtitle, method, *parameters):
    return {"Title": title, "SubTitle": subtitle, "IcoPath": "icon.png", "JsonRPCAction": {"method": method, "parameters": list(parameters)}}


def query(text="", *_):
    text = text.strip()
    if not text:
        return [result("Read the clipboard aloud", "Copy any text first", "read"), result("Stop speaking", "", "stop")]
    return [result(text, "Press Enter to hear it", "speak", text), result("Save it as a WAV file", "On your Desktop", "save", text)]


def stop():
    try:
        with open(SPEAKING) as f:
            subprocess.run(["taskkill", "/F", "/PID", str(int(f.read())), "/FI", "IMAGENAME eq python*"], capture_output=True, creationflags=0x08000000)
        os.remove(SPEAKING)
    except (FileNotFoundError, ValueError):
        pass


def speak(text):
    """In a process of its own, so that Flow is free at once."""
    stop()
    child = subprocess.Popen([sys.executable, os.path.abspath(__file__), "--speak"], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL, creationflags=0x08000000)
    with open(SPEAKING, "w") as f:
        f.write(str(child.pid))
    child.stdin.write(text.encode("utf-8", "replace"))
    child.stdin.close()


def aloud(text):
    import io
    import wave
    import winsound

    from kanti_voice import RATE, Voice, pieces

    voice = Voice(HERE)
    for piece in pieces(text):
        memory = io.BytesIO()
        with wave.open(memory, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(voice.say(piece))
        winsound.PlaySound(memory.getvalue(), winsound.SND_MEMORY)


def save(text):
    from kanti_voice import Voice

    desktop = os.path.join(os.path.expanduser("~"), "Desktop")
    name = re.sub(r'[\\/:*?"<>|\x00-\x1f]+', " ", text)[:40].strip(" .") or "Kanti"
    path = os.path.join(desktop if os.path.isdir(desktop) else os.path.expanduser("~"), name + ".wav")
    Voice(HERE).write(text, path)
    subprocess.Popen(["explorer", "/select,", path])


def main():
    if sys.argv[1:] == ["--speak"]:
        return aloud(sys.stdin.buffer.read().decode("utf-8", "replace"))
    call = json.loads(sys.argv[1])
    method, parameters = call["method"], call.get("parameters") or []
    if method == "query":
        print(json.dumps({"result": query(*parameters)}))
    elif method == "speak":
        speak(parameters[0])
    elif method == "read":
        speak(clipboard())
    elif method == "save":
        save(parameters[0])
    elif method == "stop":
        stop()


if __name__ == "__main__":
    main()
