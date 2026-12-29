import tkinter as tk
from tkinter import filedialog, messagebox
import os, shutil, tempfile, threading, queue, winsound
from kanti_tts import write_wav

root = tk.Tk()
root.title("Kanti Tiny")
root.geometry("760x620")
root.minsize(600, 500)
root.configure(bg="#101722")
clip_dir = tempfile.TemporaryDirectory()
clip = os.path.join(clip_dir.name, "clip.wav")
results = queue.Queue()
status = tk.StringVar(value="Type text, then generate a clip.")
has_clip = False

def replay():
    if has_clip:
       winsound.PlaySound(clip, winsound.SND_FILENAME | winsound.SND_ASYNC)
       status.set("Playing the last generated clip.")

def stop_audio():
    winsound.PlaySound(None, 0)
    status.set("Playback stopped.")

def worker(content):
    try: write_wav(clip, content); results.put("")
    except Exception as exc: results.put(str(exc))

def generate():
    global has_clip
    content = editor.get("1.0", "end-1c").strip()
    if not content: messagebox.showinfo("Kanti Tiny", "Enter some text first."); return
    has_clip = False; winsound.PlaySound(None, 0)
    for b in (make_btn, replay_btn, save_btn): b.config(state="disabled")
    status.set("Generating speech locally...")
    threading.Thread(target=worker, args=(content,), daemon=True).start()

def poll():
    global has_clip
    try: error = results.get_nowait()
    except queue.Empty: root.after(150, poll); return
    make_btn.config(state="normal")
    if error:
       status.set("Generation failed.")
       messagebox.showerror("Kanti Tiny", error)
    else:
       has_clip = True
       replay_btn.config(state="normal"); save_btn.config(state="normal")
       replay()
    root.after(150, poll)

def save():
    path = filedialog.asksaveasfilename(defaultextension=".wav", filetypes=[("WAV audio", "*.wav")])
    if not path: return
    try: shutil.copyfile(clip, path); status.set("WAV saved.")
    except OSError as exc: messagebox.showerror("Could not save", str(exc))

panel = tk.Frame(root, bg="#101722")
panel.pack(fill="both", expand=True, padx=32, pady=28)
tk.Label(panel, text="Kanti Tiny", bg="#101722", fg="white", font=("Segoe UI", 24, "bold")).pack(anchor="w")
tk.Label(panel, text="Offline text to speech  |  English voice", bg="#101722", fg="#9aacc4", font=("Segoe UI", 11)).pack(anchor="w", pady=(2, 22))
tk.Label(panel, text="Your text", bg="#101722", fg="white", font=("Segoe UI", 11, "bold")).pack(anchor="w")
editor = tk.Text(panel, wrap="word", bg="#202d3d", fg="white", insertbackground="white", relief="flat", padx=14, pady=14, font=("Segoe UI", 13))
editor.pack(fill="both", expand=True, pady=(8, 16))
row = tk.Frame(panel, bg="#101722")
row.pack(fill="x")

def button(label, command, color="#27364a"):
    return tk.Button(row, text=label, command=command, bg=color, fg="white", relief="flat", padx=12, pady=8, font=("Segoe UI", 10, "bold"))

editor.config(height=8)
make_btn = button("Generate & play", generate, "#426cd4")
make_btn.pack(side="left", padx=(0, 8))
replay_btn = button("Replay", replay)
replay_btn.pack(side="left", padx=(0, 8))
stop_btn = button("Stop", stop_audio)
stop_btn.pack(side="left", padx=(0, 8))
save_btn = button("Save WAV", save)
save_btn.pack(side="left")
replay_btn.config(state="disabled"); save_btn.config(state="disabled")
tk.Label(panel, textvariable=status, bg="#101722", fg="#b8c7db", font=("Segoe UI", 10)).pack(anchor="w", pady=(16, 0))
tk.Label(panel, text="Save a clip before closing or generating again.", bg="#101722", fg="#8295ad").pack(anchor="w", pady=(6, 0))
root.protocol("WM_DELETE_WINDOW", lambda: (winsound.PlaySound(None, 0), root.destroy()))
editor.focus_set()
root.after(150, poll)
root.mainloop()
