;;; init-org-cjk-emphasis.el --- CJK inline emphasis support for Org mode -*- lexical-binding: t; -*-

;; Adapted from Ihor Radchenko's 2025-12-26 [PATCH v3] WIP:
;; "Org markup: Allow Unicode punctuation and breakable symbols around emphasis"
;; (https://list.orgmode.org/orgmode/874ipdimin.fsf@localhost/)
;; Targeted at Org 10.0-pre (and compatible with built-in Org 9.8.x).

;;; Code:

(require 'cl-lib)
(require 'rx)
(require 'org)
(require 'org-element)
(require 'org-font-lock nil t)

(defvar org-emph-re)
(defvar org-verbatim-re)
(defvar org-emphasis-alist)
(defvar org-emphasis-regexp-components)
(defvar org-hide-emphasis-markers)
(defvar org-hidden-text-functions)

(declare-function org-element-context "org-element" (&optional element))
(declare-function org-element-type-p "org-element-ast" (node types))
(declare-function org-element-begin "org-element-ast" (node))
(declare-function org-element-create "org-element-ast" (type &optional props &rest children))
(declare-function org-element-deferred-create "org-element-ast" (value fn &rest args))
(declare-function org-element--substring "org-element" (element beg end))
(declare-function org-remove-flyspell-overlays-in "org" (beg end))
(declare-function org-at-comment-p "org" ())
(declare-function org-rear-nonsticky-at "org-font-lock" (pos))
(declare-function org-region-active-p "org-macs" ())

(defvar org-element-category-table
  (let ((category-table (copy-category-table))
        (uniprop-table (unicode-property-table-internal 'general-category)))
    ;; Define categories
    (define-category ?{ "Opening punctuation" category-table)
    (define-category ?} "Closing punctuation" category-table)
    (define-category ?\[ "Initial quote" category-table)
    (define-category ?\] "Final quote" category-table)
    (define-category ?- "Dash" category-table)
    (define-category ?, "Other punctuation" category-table)
    (define-category ?/ "Other punctuation non-terminal" category-table)
    ;; Map characters to categories according to their general-category
    (rx-let ((terminal-punctuation
              ;; See https://www.unicode.org/Public/UCD/latest/ucd/PropList.txt
              (any ?\x0021 ?\x002C ?\x002E (?\x003A . ?\x003B) ?\x003F ?\x037E
                   ?\x0387 ?\x0589 ?\x05C3 ?\x060C ?\x061B (?\x061D . ?\x061F) ?\x06D4
                   (?\x0700 . ?\x070A) ?\x070C (?\x07F8 . ?\x07F9) (?\x0830 . ?\x0835)
                   (?\x0837 . ?\x083E) ?\x085E (?\x0964 . ?\x0965) (?\x0E5A . ?\x0E5B)
                   ?\x0F08 (?\x0F0D . ?\x0F12) (?\x104A . ?\x104B) (?\x1361 . ?\x1368)
                   ?\x166E (?\x16EB . ?\x16ED) (?\x1735 . ?\x1736) (?\x17D4 . ?\x17D6)
                   ?\x17DA (?\x1802 . ?\x1805) (?\x1808 . ?\x1809) (?\x1944 . ?\x1945)
                   (?\x1AA8 . ?\x1AAB) (?\x1B4E . ?\x1B4F) (?\x1B5A . ?\x1B5B) (?\x1B5D . ?\x1B5F)
                   (?\x1B7D . ?\x1B7F) (?\x1C3B . ?\x1C3F) (?\x1C7E . ?\x1C7F)
                   ?\x2024 (?\x203C . ?\x203D) (?\x2047 . ?\x2049) (?\x2CF9 . ?\x2CFB)
                   ?\x2E2E ?\x2E3C ?\x2E41 ?\x2E4C (?\x2E4E . ?\x2E4F)
                   (?\x2E53 . ?\x2E54) (?\x3001 . ?\x3002) (?\xA4FE . ?\xA4FF) (?\xA60D . ?\xA60F)
                   (?\xA6F3 . ?\xA6F7) (?\xA876 . ?\xA877) (?\xA8CE . ?\xA8CF) ?\xA92F
                   (?\xA9C7 . ?\xA9C9) (?\xAA5D . ?\xAA5F) ?\xAADF (?\xAAF0 . ?\xAAF1) ?\xABEB
                   ?\xFE12 (?\xFE15 . ?\xFE16) (?\xFE50 . ?\xFE52) (?\xFE54 . ?\xFE57) ?\xFF01
                   ?\xFF0C ?\xFF0E (?\xFF1A . ?\xFF1B) ?\xFF1F ?\xFF61 ?\xFF64 ?\x1039F ?\x103D0
                   ?\x10857 ?\x1091F (?\x10A56 . ?\x10A57) (?\x10AF0 . ?\x10AF5)
                   (?\x10B3A . ?\x10B3F) (?\x10B99 . ?\x10B9C) (?\x10F55 . ?\x10F59)
                   (?\x10F86 . ?\x10F89) (?\x11047 . ?\x1104D) (?\x110BE . ?\x110C1)
                   (?\x11141 . ?\x11143) (?\x111C5 . ?\x111C6) ?\x111CD (?\x111DE . ?\x111DF)
                   (?\x11238 . ?\x1123C) ?\x112A9 (?\x113D4 . ?\x113D5) (?\x1144B . ?\x1144D)
                   (?\x1145A . ?\x1145B) (?\x115C2 . ?\x115C5) (?\x115C9 . ?\x115D7)
                   (?\x11641 . ?\x11642) (?\x1173C . ?\x1173E) ?\x11944 ?\x11946
                   (?\x11A42 . ?\x11A43) (?\x11A9B . ?\x11A9C) (?\x11AA1 . ?\x11AA2)
                   (?\x11C41 . ?\x11C43) ?\x11C71 (?\x11EF7 . ?\x11EF8)
                   (?\x11F43 . ?\x11F44) (?\x12470 . ?\x12474) (?\x16A6E . ?\x16A6F)
                   ?\x16AF5 (?\x16B37 . ?\x16B39) ?\x16B44 (?\x16D6E . ?\x16D6F)
                   (?\x16E97 . ?\x16E98) ?\x1BC9F (?\x1DA87 . ?\x1DA8A))))
      (let ((term-re (rx terminal-punctuation)))
        (map-char-table
         (lambda (key val)
           (pcase val
             ('Ps (modify-category-entry key ?{ category-table))
             ('Pe (modify-category-entry key ?} category-table))
             ('Pi (modify-category-entry key ?\[ category-table))
             ('Pf (modify-category-entry key ?\] category-table))
             ('Pd (modify-category-entry key ?- category-table))
             ('Po (modify-category-entry key ?, category-table)
                  (mapc
                   (lambda (c)
                     (unless (string-match-p term-re (make-string 1 c))
                       (modify-category-entry c ?/ category-table)))
                   (if (consp key)
                       (cl-loop for c from (car key) to (cdr key) collect c)
                     (list key))))))
         uniprop-table)))
    category-table)
  "Category table for Org buffers.
The table defines additional Unicode categories:
- ?{ for opening punctuation
- ?} for closing punctuation
- ?[ for opening quote
- ?] for closing quote
- ?- for dash-like
- ?, for other punctuation.
- ?/ for other punctuation that is non-terminal (not .,!? and similar).
These categories are necessary for parsing emphasis.")

(defconst org-element-emphasis-pre-re
  (rx (or line-start space
          ;; opening punctuation
          (category ?{) (category ?\[)
          ;; dashes
          (category ?-)
          ;; other punctuation, except Terminal_Punctuation=True
          (category ?/)
          ;; Chinese, Japanese, and other breakable characters
          (category ?|)))
  "Regexp matching character before opening emphasis marker.
Assumes that `org-element-category-table' is active.")

(defconst org-element-emphasis-post-re
  (rx (or space
          ;; closing punctuation
          (category ?}) (category ?\])
          ;; dashes, other punctuation
          (category ?-) (category ?,)
          ;; Chinese, Japanese, and other breakable characters
          (category ?|)
          line-end))
  "Regexp matching character after closing emphasis marker.
Assumes that `org-element-category-table' is active.")

(defun org-element--parse-generic-emphasis (mark type)
  "Parse emphasis object at point, if any.

MARK is the delimiter string used.  TYPE is a symbol among
`bold', `code', `italic', `strike-through', `underline', and
`verbatim'.

Assume point is at first MARK."
  (save-excursion
    (let ((origin (point)))
      (unless (bolp) (forward-char -1))
      (let ((opening-re
             (rx-to-string
              `(seq (regexp ,org-element-emphasis-pre-re)
                    ,mark
                    (not space)))))
        (when (looking-at-p opening-re)
          (goto-char (1+ origin))
          (let ((closing-re
                 (rx-to-string
                  `(seq
                    (not space)
                    (group ,mark)
                    (regexp ,org-element-emphasis-post-re)))))
            (when (re-search-forward closing-re nil t)
              (let ((closing (match-end 1)))
                (goto-char closing)
                (let* ((post-blank (skip-chars-forward " \t"))
                       (contents-begin (1+ origin))
                       (contents-end (1- closing)))
                  (org-element-create
                   type
                   (append
                    (list :begin origin
                          :end (point)
                          :post-blank post-blank)
                    (if (memq type '(code verbatim))
                        (list :value
                              (and (memq type '(code verbatim))
                                   (org-element-deferred-create
                                    t #'org-element--substring
                                    (- contents-begin origin)
                                    (- contents-end origin))))
                      (list :contents-begin contents-begin
                            :contents-end contents-end)))))))))))))

(defun org-set-emph-re (var val)
  "Set variable and compute the emphasis regular expression."
  (set-default-toplevel-value var val)
  (when (and (boundp 'org-emphasis-alist)
             (boundp 'org-emphasis-regexp-components)
             org-emphasis-alist org-emphasis-regexp-components)
    (pcase-let*
        ((`(,pre ,post ,border ,body ,nl) org-emphasis-regexp-components)
         (body (if (<= nl 0) body
                 (format "%s*?\\(?:\n%s*?\\)\\{0,%d\\}" body body nl)))
         (template
          ;; See `org-element--parse-generic-emphasis'
          (format (concat "\\(%s\\)" ;before markers
                          "\\(\\([%%s]\\)\\([^%s]\\|[^%s]%s[^%s]\\)\\3\\)"
                          "\\(%s\\)") ;after markers
                  (if pre (format "[%s]\\|^" pre) org-element-emphasis-pre-re)
                  border border body border
                  (if post (format "[%s]\\|$" post) org-element-emphasis-post-re))))
      (setq org-emph-re (format template "*/_+"))
      (setq org-verbatim-re (format template "=~")))))

(defun org-do-emphasis-faces (limit)
  "Run through the buffer and emphasize strings."
  (let ((quick-re (format "\\(%s\\)\\([~=*/_+]\\)"
                          (if (car org-emphasis-regexp-components)
                              (format "[%s]\\|^" (car org-emphasis-regexp-components))
                            org-element-emphasis-pre-re))))
    (catch :exit
      (while (re-search-forward quick-re limit t)
        (let* ((marker (match-string 2))
               (verbatim? (member marker '("~" "=")))
               (context (save-match-data
                          (save-excursion
                            (goto-char (match-beginning 2))
                            (org-element-context)))))
          (when (save-excursion
                  (goto-char (match-beginning 0))
                  (and
                   (org-element-type-p
                    context
                    '(bold code italic strike-through underline verbatim))
                   (equal (match-beginning 2) (org-element-begin context))
                   ;; Match full emphasis markup regexp.
                   (looking-at (if verbatim? org-verbatim-re org-emph-re))))
            (pcase-let ((`(,_ ,face ,_) (assoc marker org-emphasis-alist))
                        (m (if org-hide-emphasis-markers 4 2)))
              (font-lock-prepend-text-property
               (match-beginning m) (match-end m) 'face face)
              (when verbatim?
                (org-remove-flyspell-overlays-in
                 (match-beginning 0) (match-end 0))
                (remove-text-properties (match-beginning 2) (match-end 2)
                                        '(display t invisible t intangible t)))
              (add-text-properties (match-beginning 2) (match-end 2)
                                   '(font-lock-multiline t org-emphasis t))
              (when (and org-hide-emphasis-markers
                         (not (org-at-comment-p)))
                (add-text-properties (match-end 4) (match-beginning 5)
                                     '(invisible org-emphasis))
                (org-rear-nonsticky-at (match-beginning 5))
                (add-text-properties (match-beginning 3) (match-end 3)
                                     '(invisible org-emphasis))
                (when (boundp 'org-hidden-text-functions)
                  (run-hook-with-args 'org-hidden-text-functions 'emphasis
                                      (match-beginning 2) (match-end 2)
                                      (match-beginning 4) (match-end 4))))
              (throw :exit t))))))))

(defun org-emphasize (&optional char)
  "Insert or change an emphasis, i.e. a font like bold or italic.
If there is an active region, change that region to a new emphasis.
If there is no region, just insert the marker characters and position
the cursor between them.
CHAR should be the marker character.  If it is a space, it means to
remove the emphasis of the selected region.
If CHAR is not given (for example in an interactive call) it will be
prompted for."
  (interactive nil org-mode)
  (let ((erc org-emphasis-regexp-components)
        (string "") beg end move s)
    (if (org-region-active-p)
        (setq beg (region-beginning)
              end (region-end)
              string (buffer-substring beg end))
      (setq move t))

    (unless char
      (message "Emphasis marker or tag: [%s]"
               (mapconcat #'car org-emphasis-alist ""))
      (setq char (read-char-exclusive)))
    (if (equal char ?\s)
        (setq s ""
              move nil)
      (unless (assoc (char-to-string char) org-emphasis-alist)
        (user-error "No such emphasis marker: \"%c\"" char))
      (setq s (char-to-string char)))
    (while (and (> (length string) 1)
                (equal (substring string 0 1) (substring string -1))
                (assoc (substring string 0 1) org-emphasis-alist))
      (setq string (substring string 1 -1)))
    (setq string (concat s string s))
    (when beg (delete-region beg end))
    (unless (or (bolp)
                (string-match
                 (if (nth 0 erc) (concat "[" (nth 0 erc) "\n]")
                   (rx (or (regexp org-element-emphasis-pre-re)
                           "\n")))
                 (char-to-string (char-before (point)))))
      (insert " "))
    (unless (or (eobp)
                (string-match
                 (if (nth 1 erc) (concat "[" (nth 1 erc) "\n]")
                   (rx (or (regexp org-element-emphasis-post-re)
                           "\n")))
                 (char-to-string (char-after (point)))))
      (insert " ") (backward-char 1))
    (insert string)
    (and move (backward-char 1))))

(defun kazure/org-set-element-category-table (&rest _)
  "Activate `org-element-category-table' in Org buffers."
  (set-category-table org-element-category-table))

(org-set-emph-re 'org-emphasis-regexp-components '(nil nil "[:space:]" "." 1))

(add-hook 'org-mode-hook #'kazure/org-set-element-category-table -100)
;; `org-element--generate-copy-script' initializes export/parse temp buffers
;; inside `delay-mode-hooks', so `org-mode-hook' is skipped there.
(advice-add 'org-mode :after #'kazure/org-set-element-category-table)

(provide 'init-org-cjk-emphasis)

;;; init-org-cjk-emphasis.el ends here
