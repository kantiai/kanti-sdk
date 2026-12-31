/* Kanti Reader for Windows: paste a text, press Read, follow the marked sentence, or save it as an audio file.
   Plain Win32, one file. The voice is in ../engine and ../native. Apache-2.0. */
#define UNICODE
#define _UNICODE
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <commctrl.h>
#include <commdlg.h>
#include <mmsystem.h>
#include <process.h>
#include <richedit.h>
#include <shellapi.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <wctype.h>
#include "kanti_lib.h"

enum { ID_TEXT = 100, ID_READ, ID_STOP, ID_SAVE, ID_OPEN, ID_STATUS };
enum { WM_MARK = WM_APP + 1, WM_DONE }; /* from the voice thread to the window */
#define LONGEST 300
#define RATE 24000

typedef struct { int from, to; } Piece; /* places in the text, in characters */
typedef struct { wchar_t *text; Piece *piece; int n, base; wchar_t path[MAX_PATH]; } Job;

static HWND win, box, button[4], status;
static HFONT font, big;
static HANDLE thread;
static volatile LONG stopping;

/* "Dr. Lee" is one sentence, and so is "J. Smith". */
static int title(const wchar_t *t, int from, int dot)
{
	static const wchar_t *const known[] = { L"Mr", L"Mrs", L"Ms", L"Dr", L"Prof", L"St", L"Mt", L"Rev" };
	int a = dot;
	while (a > from && iswalnum(t[a - 1])) a--;
	if (dot - a == 1) return iswupper(t[a]) != 0;
	for (int i = 0; i < 8; i++)
		if ((int)wcslen(known[i]) == dot - a && !wcsncmp(known[i], t + a, dot - a)) return 1;
	return 0;
}

/* Sentences. A new line always ends one. */
static int split(const wchar_t *t, Piece *out, int max)
{
	int n = 0, i = 0, len = (int)wcslen(t);
	while (i < len && n < max) {
		while (i < len && iswspace(t[i])) i++;
		int from = i, space = 0, words = 0;
		for (; i < len; i++) {
			if (t[i] == L'\r' || t[i] == L'\n') break;
			if (iswalnum(t[i])) words = 1;
			if (iswspace(t[i])) {
				int k = i - 1;
				while (k > from && wcschr(L"\"')]\x201D\x2019", t[k])) k--;
				if (wcschr(L".!?\x2026", t[k]) && !(t[k] == L'.' && title(t, from, k)) && i + 1 < len && (iswupper(t[i + 1]) || iswdigit(t[i + 1]) || wcschr(L"\"'(\x201C\x2018", t[i + 1]))) break;
				space = i;
			}
			if (i - from >= LONGEST) { if (space > from) i = space; break; }
		}
		if (words && i > from) { out[n].from = from; out[n++].to = i; }
	}
	return n;
}

static int say(const wchar_t *t, Piece p, int16_t **pcm)
{
	char utf8[LONGEST * 4 + 8];
	int n = WideCharToMultiByte(CP_UTF8, 0, t + p.from, p.to - p.from, utf8, sizeof utf8 - 1, NULL, NULL);
	utf8[n] = 0;
	*pcm = NULL;
	return kanti_say_pcm(utf8, KANTI_DEFAULT_SEED, pcm);
}

static void header(uint8_t *h, uint32_t bytes)
{
	uint32_t v[] = { 0x46464952, 36 + bytes, 0x45564157, 0x20746d66, 16, 0x00010001, RATE, RATE * 2, 0x00100002, 0x61746164, bytes };
	memcpy(h, v, 44);
}

static unsigned __stdcall read_aloud(void *arg)
{
	Job *j = arg;
	HWAVEOUT out;
	WAVEFORMATEX f = { WAVE_FORMAT_PCM, 1, RATE, RATE * 2, 2, 16, 0 };
	int bad = waveOutOpen(&out, WAVE_MAPPER, &f, 0, 0, CALLBACK_NULL) != MMSYSERR_NOERROR;
	for (int i = 0; i < j->n && !stopping && !bad; i++) {
		int16_t *pcm;
		int n = say(j->text, j->piece[i], &pcm);
		if (n > 0 && !stopping) {
			WAVEHDR w = { .lpData = (LPSTR)pcm, .dwBufferLength = (DWORD)n * 2 };
			PostMessage(win, WM_MARK, (WPARAM)(j->base + j->piece[i].from), (LPARAM)(j->base + j->piece[i].to));
			bad = waveOutPrepareHeader(out, &w, sizeof w) || waveOutWrite(out, &w, sizeof w);
			while (!bad && !(w.dwFlags & WHDR_DONE)) {
				Sleep(10);
				if (stopping) waveOutReset(out);
			}
			waveOutUnprepareHeader(out, &w, sizeof w);
			if (!stopping) Sleep(120); /* a breath between sentences */
		}
		kanti_free(pcm);
	}
	if (!bad) waveOutClose(out);
	PostMessage(win, WM_DONE, bad, 0);
	free(j->text); free(j->piece); free(j);
	return 0;
}

static unsigned __stdcall save_audio(void *arg)
{
	Job *j = arg;
	static const int16_t pause[RATE / 4];
	uint8_t h[44] = { 0 };
	uint32_t bytes = 0;
	int ok = 0;
	FILE *f = _wfopen(j->path, L"wb");
	if (f) {
		ok = fwrite(h, 44, 1, f) == 1;
		for (int i = 0; ok && i < j->n && !stopping; i++) {
			int16_t *pcm;
			int n = say(j->text, j->piece[i], &pcm);
			if (n > 0) {
				ok = fwrite(pcm, 2, (size_t)n, f) == (size_t)n && fwrite(pause, sizeof pause, 1, f) == 1;
				bytes += (uint32_t)n * 2 + sizeof pause;
			}
			kanti_free(pcm);
			PostMessage(win, WM_MARK, (WPARAM)-1, (i + 1) * 100 / j->n);
		}
		header(h, bytes);
		ok = ok && !fseek(f, 0, SEEK_SET) && fwrite(h, 44, 1, f) == 1;
		ok = !fclose(f) && ok;
		if (!ok || stopping) _wremove(j->path);
	}
	PostMessage(win, WM_DONE, stopping ? 0 : ok ? 2 : 3, (LPARAM)(bytes / 2 / RATE));
	free(j->text); free(j->piece); free(j);
	return 0;
}

static void tell(const wchar_t *s) { SetWindowTextW(status, s); }

static void buttons(int busy)
{
	EnableWindow(button[0], !busy); EnableWindow(button[1], busy); EnableWindow(button[2], !busy); EnableWindow(button[3], !busy);
	SendMessage(box, EM_SETREADONLY, busy, 0);
}

static void halt(void)
{
	if (!thread) return;
	InterlockedExchange(&stopping, 1);
	WaitForSingleObject(thread, INFINITE);
	CloseHandle(thread);
	thread = NULL;
}

/* The marked part, or the text from the sentence at the caret to the end. */
static Job *job(int whole)
{
	GETTEXTLENGTHEX q = { GTL_PRECISE | GTL_NUMCHARS, 1200 };
	int len = (int)SendMessage(box, EM_GETTEXTLENGTHEX, (WPARAM)&q, 0);
	CHARRANGE r;
	SendMessage(box, EM_EXGETSEL, 0, (LPARAM)&r);
	Job *j = calloc(1, sizeof *j);
	wchar_t *all = calloc((size_t)len + 1, sizeof *all);
	Piece *p = calloc((size_t)len / 2 + 1, sizeof *p);
	if (!j || !all || !p) { free(j); free(all); free(p); return NULL; }
	TEXTRANGEW t = { { 0, len }, all };
	SendMessage(box, EM_GETTEXTRANGE, 0, (LPARAM)&t);
	if (!whole && r.cpMax > r.cpMin) {
		memmove(all, all + r.cpMin, (size_t)(r.cpMax - r.cpMin) * sizeof *all);
		all[r.cpMax - r.cpMin] = 0;
		j->base = r.cpMin;
	}
	j->text = all; j->piece = p; j->n = split(all, p, len / 2 + 1);
	if (!whole && r.cpMax == r.cpMin) {
		int first = 0;
		while (first < j->n && p[first].to < r.cpMin) first++;
		if (first < j->n) { memmove(p, p + first, (size_t)(j->n - first) * sizeof *p); j->n -= first; }
	}
	return j;
}

static void begin(unsigned(__stdcall *work)(void *), Job *j)
{
	if (!j || !j->n) {
		if (j) { free(j->text); free(j->piece); free(j); }
		tell(L"Write or paste some text first.");
		return;
	}
	halt();
	stopping = 0;
	buttons(1);
	SetFocus(button[1]);
	thread = (HANDLE)_beginthreadex(NULL, 0, work, j, 0, NULL);
	if (!thread) { buttons(0); tell(L"Windows could not start the voice."); }
}

static void open_file(const wchar_t *path)
{
	FILE *f = _wfopen(path, L"rb");
	if (!f) { tell(L"This file could not be opened."); return; }
	fseek(f, 0, SEEK_END);
	long n = ftell(f);
	rewind(f);
	char *raw = n >= 0 && n < 20000000 ? calloc((size_t)n + 2, 1) : NULL;
	if (raw && fread(raw, 1, (size_t)n, f) == (size_t)n) {
		wchar_t *w = NULL;
		if (n > 1 && (uint8_t)raw[0] == 0xFF && (uint8_t)raw[1] == 0xFE) SetWindowTextW(box, (wchar_t *)raw + 1);
		else {
			const char *s = n > 2 && !memcmp(raw, "\xEF\xBB\xBF", 3) ? raw + 3 : raw;
			UINT cp = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s, -1, NULL, 0) ? CP_UTF8 : CP_ACP;
			int k = MultiByteToWideChar(cp, 0, s, -1, NULL, 0);
			w = calloc((size_t)k + 1, sizeof *w);
			if (w) { MultiByteToWideChar(cp, 0, s, -1, w, k); SetWindowTextW(box, w); }
			free(w);
		}
		tell(L"Press Read, or F5.");
	} else tell(L"This file could not be read.");
	free(raw);
	fclose(f);
}

static void layout(void)
{
	RECT r;
	GetClientRect(win, &r);
	int d = (int)GetDpiForWindow(win), m = MulDiv(16, d, 96), h = MulDiv(36, d, 96), x = m, y = r.bottom - m - h;
	static const int wide[] = { 96, 96, 130, 110 };
	MoveWindow(box, m, m, r.right - 2 * m, y - 2 * m, TRUE);
	for (int i = 0; i < 4; i++) { int w = MulDiv(wide[i], d, 96); MoveWindow(button[i], x, y, w, h, TRUE); x += w + m / 2; }
	MoveWindow(status, x + m / 2, y + MulDiv(9, d, 96), r.right - x - m - m / 2, h, TRUE);
}

static void fonts(void)
{
	int d = (int)GetDpiForWindow(win);
	if (font) { DeleteObject(font); DeleteObject(big); }
	font = CreateFontW(-MulDiv(14, d, 96), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, L"Segoe UI");
	big = CreateFontW(-MulDiv(20, d, 96), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, L"Segoe UI");
	for (int i = 0; i < 4; i++) SendMessage(button[i], WM_SETFONT, (WPARAM)font, TRUE);
	SendMessage(status, WM_SETFONT, (WPARAM)font, TRUE);
	SendMessage(box, WM_SETFONT, (WPARAM)big, TRUE);
}

static LRESULT CALLBACK proc(HWND w, UINT m, WPARAM a, LPARAM b)
{
	wchar_t s[MAX_PATH + 80];
	switch (m) {
	case WM_SIZE: layout(); return 0;
	case WM_DPICHANGED: {
		RECT *r = (RECT *)b;
		SetWindowPos(w, NULL, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER);
		fonts(); layout();
		return 0;
	}
	case WM_GETMINMAXINFO: ((MINMAXINFO *)b)->ptMinTrackSize = (POINT){ 640, 360 }; return 0;
	case WM_CTLCOLORSTATIC: SetBkColor((HDC)a, GetSysColor(COLOR_WINDOW)); return (LRESULT)GetSysColorBrush(COLOR_WINDOW);
	case WM_SETFOCUS: SetFocus(box); return 0;
	case WM_DROPFILES:
		if (IsWindowEnabled(button[0]) && DragQueryFileW((HDROP)a, 0, s, MAX_PATH)) open_file(s);
		DragFinish((HDROP)a);
		return 0;
	case WM_MARK:
		if ((LONG_PTR)a >= 0) {
			CHARRANGE r = { (LONG)a, (LONG)b };
			SendMessage(box, EM_EXSETSEL, 0, (LPARAM)&r);
			SendMessage(box, EM_SCROLLCARET, 0, 0);
			tell(L"Reading. Press Stop, or Esc.");
		} else { swprintf(s, 60, L"Saving, %d of 100", (int)b); tell(s); }
		return 0;
	case WM_DONE:
		if (thread && WaitForSingleObject(thread, 2000) == WAIT_OBJECT_0) { CloseHandle(thread); thread = NULL; }
		buttons(0);
		SetFocus(box);
		if (a == 2) swprintf(s, 80, L"Saved, %d min %d s.", (int)b / 60, (int)b % 60);
		tell(a == 1 ? L"Windows found nothing to play the sound on." : a == 2 ? s : a == 3 ? L"The file could not be written." : L"");
		return 0;
	case WM_COMMAND:
		switch (LOWORD(a)) {
		case ID_READ: if (IsWindowEnabled(button[0])) begin(read_aloud, job(0)); return 0;
		case ID_STOP: case IDCANCEL: halt(); return 0;
		case ID_OPEN: case ID_SAVE: {
			if (!IsWindowEnabled(button[0])) return 0;
			int save = LOWORD(a) == ID_SAVE;
			wchar_t path[MAX_PATH] = L"";
			if (save) wcscpy(path, L"Kanti.wav");
			OPENFILENAMEW o = { .lStructSize = sizeof o, .hwndOwner = w, .lpstrFile = path, .nMaxFile = MAX_PATH,
				.lpstrFilter = save ? L"Audio (*.wav)\0*.wav\0" : L"Text (*.txt, *.md)\0*.txt;*.md\0All files\0*.*\0",
				.lpstrDefExt = save ? L"wav" : L"txt", .Flags = OFN_NOCHANGEDIR | (save ? OFN_OVERWRITEPROMPT : OFN_FILEMUSTEXIST) };
			if (!(save ? GetSaveFileNameW(&o) : GetOpenFileNameW(&o))) return 0;
			if (!save) { open_file(path); return 0; }
			Job *j = job(1);
			if (j) wcscpy(j->path, path);
			begin(save_audio, j);
			return 0;
		}
		}
		break;
	case WM_CLOSE: halt(); DestroyWindow(w); return 0;
	case WM_DESTROY: PostQuitMessage(0); return 0;
	}
	return DefWindowProcW(w, m, a, b);
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE prev, LPWSTR line, int show)
{
	(void)prev; (void)line;
	INITCOMMONCONTROLSEX cc = { sizeof cc, ICC_STANDARD_CLASSES };
	InitCommonControlsEx(&cc);
	LoadLibraryW(L"Msftedit.dll");
	kanti_init();
	WNDCLASSEXW c = { .cbSize = sizeof c, .lpfnWndProc = proc, .hInstance = inst, .hCursor = LoadCursor(NULL, IDC_ARROW),
		.hbrBackground = GetSysColorBrush(COLOR_WINDOW), .lpszClassName = L"KantiReader", .hIcon = LoadIcon(inst, MAKEINTRESOURCE(1)), .hIconSm = LoadIcon(inst, MAKEINTRESOURCE(1)) };
	RegisterClassExW(&c);
	int d = (int)GetDpiForSystem();
	win = CreateWindowExW(WS_EX_ACCEPTFILES, L"KantiReader", L"Kanti Reader", WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN, CW_USEDEFAULT, CW_USEDEFAULT,
		MulDiv(860, d, 96), MulDiv(560, d, 96), NULL, NULL, inst, NULL);
	box = CreateWindowExW(0, L"RICHEDIT50W", L"", WS_CHILD | WS_VISIBLE | WS_VSCROLL | WS_TABSTOP | ES_MULTILINE | ES_AUTOVSCROLL | ES_NOHIDESEL | ES_WANTRETURN, 0, 0, 0, 0, win, (HMENU)ID_TEXT, inst, NULL);
	static const wchar_t *const names[] = { L"&Read", L"S&top", L"&Save as audio", L"&Open a file" };
	for (int i = 0; i < 4; i++)
		button[i] = CreateWindowExW(0, L"BUTTON", names[i], WS_CHILD | WS_VISIBLE | WS_TABSTOP | (i ? BS_PUSHBUTTON : BS_DEFPUSHBUTTON), 0, 0, 0, 0, win, (HMENU)(INT_PTR)(ID_READ + i), inst, NULL);
	status = CreateWindowExW(0, L"STATIC", L"Paste a text. Press Read, or F5.", WS_CHILD | WS_VISIBLE | SS_ENDELLIPSIS, 0, 0, 0, 0, win, (HMENU)ID_STATUS, inst, NULL);
	SendMessage(box, EM_SETTEXTMODE, TM_PLAINTEXT, 0);
	SendMessage(box, EM_EXLIMITTEXT, 0, 20000000);
	fonts(); layout(); buttons(0);
	int n;
	LPWSTR *arg = CommandLineToArgvW(GetCommandLineW(), &n);
	if (arg && n > 1) open_file(arg[1]);
	LocalFree(arg);
	ShowWindow(win, show);
	SetFocus(box);
	ACCEL keys[] = { { FVIRTKEY, VK_F5, ID_READ }, { FVIRTKEY, VK_ESCAPE, ID_STOP }, { FVIRTKEY | FCONTROL, 'S', ID_SAVE }, { FVIRTKEY | FCONTROL, 'O', ID_OPEN } };
	HACCEL table = CreateAcceleratorTableW(keys, 4);
	MSG m;
	while (GetMessageW(&m, NULL, 0, 0) > 0)
		if (!TranslateAcceleratorW(win, table, &m) && !IsDialogMessageW(win, &m)) { TranslateMessage(&m); DispatchMessageW(&m); }
	return 0;
}
