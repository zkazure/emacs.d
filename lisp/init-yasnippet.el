;; -*- lexical-binding: t; -*-

(add-hook 'prog-mode-hook #'yas-minor-mode)
(add-hook 'text-mode-hook #'yas-minor-mode)

;; yasnippet
(global-set-key (kbd "M-g y") #'consult-yasnippet)

(provide 'init-yasnippet)
