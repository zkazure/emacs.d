;; -*- lexical-binding: t; -*-

(defun my-open-current-dir-in-thunar()
  (interactive)
  (let ((dir (expand-file-name default-directory)))
    (start-process "thunar" nil "thunar" dir)
    (message "open %s in Thunar" dir)))
(define-key global-map (kbd "C-c o F") 'my-open-current-dir-in-thunar)

(defun my/open-current-dir-in-default-terminal ()
  "Open the current directory in the system's *default terminal*."
  (interactive)
  (if (executable-find "ghostty")
      (start-process "default-terminal-process" nil "ghostty" "+new-window")
    (start-process "default-terminal-process" nil "x-terminal-emulator")
    )
  (message "Opened default terminal in: %s" default-directory))

(global-set-key (kbd "C-c o T") 'my/open-current-dir-in-default-terminal)

;; Borg keeps package sources and their pins in this repository.
(global-set-key (kbd "C-c o b d") #'epkg-describe-package)
(global-set-key (kbd "C-c o b a") #'borg-assimilate)
(global-set-key (kbd "C-c o b b") #'borg-build)
(global-set-key (kbd "C-c o b c") #'borg-clone)
(global-set-key (kbd "C-c o b r") #'borg-remove)

(global-set-key (kbd "C-c o l") 'link-hint-open-link)
(global-set-key (kbd "C-c o L") 'link-hint-copy-link)

(setq gt-langs '(en zh))
(with-eval-after-load 'gt
  (setq gt-default-translator
        (gt-translator
         :taker   (gt-taker)  ; config the Taker
         :engines (gt-google-engine) ; specify the Engines
         :render  (gt-posframe-pop-render))))
(define-key global-map (kbd "C-c l") 'gt-translate)

(setq olivetti-style 'fancy
      olivetti-margin-width 5
      olivetti-body-width 90
      )
(add-hook 'olivetti-mode-hook
          (lambda ()
            (if olivetti-mode
                (progn
                  (when (bound-and-true-p diff-hl-mode)
                    (setq-local olivetti--diff-hl-was-on t)
                    (diff-hl-mode -1))
                  (when (boundp 'display-fill-column-indicator-mode)
                    (setq-local olivetti--fill-indicator-was-on t)
                    (display-fill-column-indicator-mode -1)))
              (progn
                (when (bound-and-true-p olivetti--diff-hl-was-on)
                  (diff-hl-mode 1)
                  (kill-local-variable 'olivetti--diff-hl-was-on))
                (when (bound-and-true-p olivetti--fill-indicator-was-on)
                  (display-fill-column-indicator-mode 1)
                  (kill-local-variable 'olivetti--fill-indicator-was-on))))))
(global-set-key (kbd "C-c o w") #'olivetti-mode)


;;; sidebar
(add-to-list 'load-path (expand-file-name "lib/treemacs/src/elisp" user-emacs-directory))
(add-to-list 'load-path (expand-file-name "lib/treemacs/src/extra" user-emacs-directory))
(autoload 'treemacs "treemacs" nil t)
(autoload 'treemacs-select-window "treemacs" nil t)
(with-eval-after-load 'treemacs
  (require 'treemacs-magit)
  (require 'treemacs-nerd-icons)
  (treemacs-nerd-icons-config)
  (treemacs-follow-mode t)
  (setq treemacs-width 30))
(global-set-key (kbd "C-c o d") #'treemacs-select-window)


(setq imenu-list-focus-after-activation nil
      imenu-list-auto-resize t
      imenu-list-size 0.16
      imenu-list-position 'left)
(global-set-key (kbd "C-c o i") #'imenu-list-smart-toggle)
(setq ediff-split-window-function #'split-window-horizontally
      ediff-keep-variants nil
      ediff-window-setup-function #'ediff-setup-windows-plain
      )


(require 'keyfreq)
(keyfreq-mode 1)
(keyfreq-autosave-mode 1)
(setq keyfreq-folder "~/.emacs.d/lib/keyfreq/")

(provide 'init-misc)
