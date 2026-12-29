;; Example Emacs setup for Kanti Tiny
(require 'kanti-tts)
(setq kanti-compile-min-seconds 5)
(kanti-compilation-notify-mode 1)
(global-set-key (kbd "C-c k r") #'kanti-read-region)
(global-set-key (kbd "C-c k e") #'kanti-read-error)
(global-set-key (kbd "C-c k x") #'kanti-stop)
