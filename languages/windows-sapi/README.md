# Windows SAPI 5 Integration Note

This note explains how to register Kanti Tiny as a Windows Speech API (SAPI 5) system voice using `libkanti` (`kanti.dll` + `kanti.h`).

## Architecture

A Windows SAPI 5 voice is an in-process COM DLL implementing `ISpTTSEngine` and `ISpObjectWithToken` (from `<sapi.h>` / `<sapiddk.h>`).

1. **Output format negotiation (`GetOutputFormat`)**:
   - Report `SPDFID_WaveFormatEx` with `WAVEFORMATEX`:
     - `wFormatTag = WAVE_FORMAT_PCM`
     - `nChannels = 1`
     - `nSamplesPerSec = 24000`
     - `wBitsPerSample = 16`
     - `nBlockAlign = 2`
     - `nAvgBytesPerSec = 48000`
2. **Synthesis (`ISpTTSEngine::Speak`)**:
   - Walk the `SPVTEXTFRAG` linked list; convert each UTF-16 `pTextStart` fragment to UTF-8 via `WideCharToMultiByte(CP_UTF8, ...)`.
   - Call `kanti_stream(utf8_text, 0, sapi_sink, &ctx)`.
   - Inside `sapi_sink(const int16_t *pcm, size_t count, void *user)`:
     - Check `if (pOutputSite->GetActions() & SPVES_ABORT) return 1;` on every 8 ms (192-sample) chunk so SAPI cancellation returns right away.
     - Write `pcm` (`count * 2` bytes) via `pOutputSite->Write(pcm, (ULONG)(count * 2), NULL)`.
3. **Registration (COM + Voice Token)**:
   - Register the COM server CLSID under `HKLM\SOFTWARE\Classes\CLSID\{...}` (for 64-bit) and `HKLM\SOFTWARE\WOW6432Node\Classes\CLSID\{...}` (for 32-bit SAPI apps).
   - Register the voice token under `HKLM\SOFTWARE\Microsoft\Speech\Voices\Tokens\KantiTiny` with `CLSID`, `Attributes\Language = 409` (en-US), `Attributes\Name = Kanti Tiny`, `Attributes\Vendor = Kanti AI`.
   - For Windows 10/11 OneCore apps (Narrator, Settings), mirror the token under `HKLM\SOFTWARE\Microsoft\Speech_OneCore\Voices\Tokens\KantiTiny`.
4. **Native library**:
   - Build `kanti.dll` (both `x86_64-windows-gnu` and `x86-windows-gnu`) via `./languages/c/cross-build.sh` or MSVC using `languages/c/CMakeLists.txt`.

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with the installer.
