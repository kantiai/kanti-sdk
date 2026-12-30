;;; kanti-tts.el --- Offline English text to speech with Kanti Tiny -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Kanti AI
;; Author: Kanti AI <desk@kantiai.com>
;; URL: https://kantiai.com
;; Version: 1.0.1
;; Package-Requires: ((emacs "27.1"))
;; Keywords: multimedia, tools, convenience

;; Licensed under the Apache License, Version 2.0 (the "License").
;; Ships NOTICE and CMUDICT-LICENSE.

;;; Commentary:

;; English text to speech in 254 KB, engine included.
;; Read regions, Flymake/Flycheck diagnostics, and long compilation finishes
;; offline with no API key.

;;; Code:

(require 'subr-x)

(declare-function flymake-diagnostics "flymake" (&optional beg end))
(declare-function flymake-diagnostic-text "flymake" (diag))

(defgroup kanti-tts nil
  "Offline English text to speech using Kanti Tiny."
  :group 'tools
  :prefix "kanti-")

(defcustom kanti-cli "kanti-tts"
  "Path to the kanti-tts CLI binary."
  :type 'string
  :group 'kanti-tts)

(defcustom kanti-seed #x5EED1234
  "Deterministic synthesis seed."
  :type 'integer
  :group 'kanti-tts)

(defcustom kanti-compile-min-seconds 5
  "Minimum compilation duration in seconds before announcing finish."
  :type 'number
  :group 'kanti-tts)

(defconst kanti-sample-rate 24000
  "Output sample rate in Hz.")

(defvar kanti--queue nil)
(defvar kanti--active-proc nil)
(defvar kanti--active-wav nil)
(defvar kanti--compile-start-time nil)

(defun kanti--resolve-cli ()
  "Return the executable path for `kanti-cli' or signal a clear error."
  (or (and (file-executable-p kanti-cli) (not (file-directory-p kanti-cli)) kanti-cli)
      (executable-find kanti-cli)
      (and (eq system-type 'windows-nt) (executable-find (concat kanti-cli ".exe")))
      (user-error "KantiError: could not find %s on PATH (customize `kanti-cli')" kanti-cli)))

(defun kanti--player-command (wav-file)
  "Return the command list to play WAV-FILE on the current OS."
  (let ((override (getenv "KANTI_AUDIO_PLAYER")))
    (cond
     ((and override (not (string-empty-p override)))
      (list override wav-file))
     ((eq system-type 'darwin) (list "afplay" wav-file))
     ((eq system-type 'windows-nt)
      (let ((esc (replace-regexp-in-string "'" "''" wav-file t t)))
        (list "powershell" "-NoProfile" "-NonInteractive" "-Command"
              (format "(New-Object System.Media.SoundPlayer '%s').PlaySync()" esc))))
     ((executable-find "paplay") (list "paplay" wav-file))
     ((executable-find "aplay") (list "aplay" "-q" wav-file))
     ((executable-find "pw-play") (list "pw-play" wav-file))
     ((executable-find "ffplay") (list "ffplay" "-nodisp" "-autoexit" "-loglevel" "quiet" wav-file))
     (t (error "No audio player found (afplay, paplay, aplay, pw-play, ffplay)")))))

(defun kanti--cleanup-wav (wav)
  "Delete temporary WAV file if it exists."
  (when (and wav (file-exists-p wav))
    (ignore-errors (delete-file wav))))

(defun kanti--drain-queue ()
  "Start synthesizing and playing the next queued utterance."
  (when (and (not kanti--active-proc) kanti--queue)
    (let* ((cli (kanti--resolve-cli))
           (item (pop kanti--queue))
           (text (plist-get item :text))
           (seed (or (plist-get item :seed) kanti-seed))
           (wav (make-temp-file "kanti-emacs-" nil ".wav"))
           (started nil))
      (unwind-protect
          (let ((proc (make-process
                       :name "kanti-tts-synth"
                       :command (list cli "--stdin" "-o" wav "--seed" (format "0x%X" seed))
                       :connection-type 'pipe
                       :sentinel
                       (lambda (p _event)
                         (when (memq (process-status p) '(exit signal))
                           (if (not (eq p kanti--active-proc))
                               (kanti--cleanup-wav wav)
                             (if (and (eq (process-status p) 'exit)
                                      (= (process-exit-status p) 0)
                                      (file-exists-p wav))
                                 (let ((play-proc
                                        (condition-case nil
                                            (make-process
                                             :name "kanti-tts-play"
                                             :command (kanti--player-command wav)
                                             :connection-type 'pipe
                                             :sentinel
                                             (lambda (pp _ev)
                                               (when (memq (process-status pp) '(exit signal))
                                                 (kanti--cleanup-wav wav)
                                                 (when (eq pp kanti--active-proc)
                                                   (setq kanti--active-proc nil
                                                         kanti--active-wav nil)
                                                   (kanti--drain-queue)))))
                                          (error nil))))
                                   (if play-proc
                                       (setq kanti--active-proc play-proc)
                                     (kanti--cleanup-wav wav)
                                     (setq kanti--active-proc nil
                                           kanti--active-wav nil)
                                     (kanti--drain-queue)))
                               (kanti--cleanup-wav wav)
                               (setq kanti--active-proc nil
                                     kanti--active-wav nil)
                               (kanti--drain-queue))))))))
            (setq kanti--active-wav wav
                  kanti--active-proc proc
                  started t)
            (process-send-string proc text)
            (process-send-eof proc))
        (unless started
          (kanti--cleanup-wav wav))))))

;;;###autoload
(defun kanti-speak (text &optional seed)
  "Speak TEXT offline using Kanti Tiny without blocking Emacs."
  (interactive "sSpeak text: ")
  (let ((clean (string-trim (or text ""))))
    (when (string-empty-p clean)
      (user-error "KantiEmptyTextError: text to speak must not be empty"))
    (setq kanti--queue (append kanti--queue (list (list :text clean :seed (or seed kanti-seed)))))
    (kanti--drain-queue)))

;;;###autoload
(defun kanti-say (text out-wav &optional seed)
  "Synthesize TEXT to 24 kHz mono WAV file at OUT-WAV."
  (let ((clean (string-trim (or text ""))))
    (when (string-empty-p clean)
      (error "KantiEmptyTextError: text to speak must not be empty"))
    (let ((cli (kanti--resolve-cli)))
      (with-temp-buffer
        (insert clean)
        (let ((rc (call-process-region
                   (point-min) (point-max) cli nil nil nil
                   "--stdin" "-o" out-wav "--seed" (format "0x%X" (or seed kanti-seed)))))
          (unless (= rc 0)
            (error "KantiSynthesisError: kanti-tts exited with %d" rc)))))
    out-wav))

;;;###autoload
(defun kanti-stop ()
  "Stop any ongoing Kanti Tiny playback and clear the queue."
  (interactive)
  (setq kanti--queue nil)
  (when (process-live-p kanti--active-proc)
    (delete-process kanti--active-proc))
  (setq kanti--active-proc nil)
  (kanti--cleanup-wav kanti--active-wav)
  (setq kanti--active-wav nil))

;;;###autoload
(defun kanti-read-region (start end)
  "Speak active region between START and END, or the current line."
  (interactive (if (use-region-p)
                   (list (region-beginning) (region-end))
                 (list (line-beginning-position) (line-end-position))))
  (kanti-speak (buffer-substring-no-properties start end)))

;;;###autoload
(defun kanti-read-error ()
  "Speak the Flymake diagnostic at point, if available."
  (interactive)
  (if (and (bound-and-true-p flymake-mode) (fboundp 'flymake-diagnostics))
      (let ((diags (flymake-diagnostics (line-beginning-position) (line-end-position))))
        (if diags
            (kanti-speak (format "Line %d: %s"
                                 (line-number-at-pos)
                                 (flymake-diagnostic-text (car diags))))
          (kanti-speak "No errors on this line.")))
    (kanti-speak (buffer-substring-no-properties (line-beginning-position) (line-end-position)))))

(defun kanti--on-compilation-start (_proc)
  "Record compilation start timestamp."
  (setq kanti--compile-start-time (float-time)))

(defun kanti--on-compilation-finish (_buf status)
  "Announce compilation completion if duration exceeds `kanti-compile-min-seconds'."
  (let ((elapsed (if kanti--compile-start-time
                     (- (float-time) kanti--compile-start-time)
                   0)))
    (setq kanti--compile-start-time nil)
    (when (>= elapsed kanti-compile-min-seconds)
      (let ((secs (max 1 (round elapsed)))
            (clean-status (string-trim status)))
        (if (string-prefix-p "finished" clean-status)
            (kanti-speak (format "Compilation finished in %d seconds." secs))
          (kanti-speak (format "Compilation failed: %s after %d seconds." clean-status secs)))))))

;;;###autoload
(define-minor-mode kanti-compilation-notify-mode
  "Speak when long compilations finish."
  :global t
  :group 'kanti-tts
  (if kanti-compilation-notify-mode
      (progn
        (add-hook 'compilation-start-hook #'kanti--on-compilation-start)
        (add-hook 'compilation-finish-functions #'kanti--on-compilation-finish))
    (remove-hook 'compilation-start-hook #'kanti--on-compilation-start)
    (remove-hook 'compilation-finish-functions #'kanti--on-compilation-finish)))

(provide 'kanti-tts)
;;; kanti-tts.el ends here
