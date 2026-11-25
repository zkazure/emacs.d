;; -*- lexical-binding: t; -*-

(require 'mermaid-mode)
(require 'pele)

(add-hook 'org-mode-hook #'pele-org-mode)
(setq pele-module-auto-install 'download)
(setq pele-module-directory (locate-user-emacs-file "var/pele/modules"))

(provide 'init-mermaid)
