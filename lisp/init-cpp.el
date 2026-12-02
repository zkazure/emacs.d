;; -*- lexical-binding: t; -*-

;; (add-hook 'c-mode-common-hook #'google-set-c-style)




(add-to-list 'auto-mode-alist
             '("\\.cu[h]?\\'" . cuda-mode))

(provide 'init-cpp)
