;; -*- lexical-binding: t; -*-

(defun dired-mark-files-by-extension (extension)
  "Mark all files with EXTENSION in the current Dired buffer."
  (interactive "sExtension: ")
  (setq extension (string-remove-prefix "." extension))
  (dired-mark-files-regexp
   (concat "\\." (regexp-quote extension) "\\'")))

(with-eval-after-load 'dired
  (define-key dired-mode-map (kbd "b") #'dired-up-directory)
  (define-key dired-mode-map (kbd "* e") #'dired-mark-files-by-extension))

(setq-default dired-dwim-target t
              dired-mouse-drag-files t)

(setq dired-kill-when-opening-new-dired-buffer t
      delete-by-moving-to-trash t)

(add-hook 'dired-mode-hook #'diredfl-mode)
(add-hook 'dired-mode-hook #'diff-hl-dired-mode)
(add-hook 'dired-mode-hook #'nerd-icons-dired-mode)
(add-hook 'dired-mode-hook #'dired-hide-details-mode)

(provide 'init-dired)
