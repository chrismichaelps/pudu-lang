;;; pudu-mode.el --- Major mode for the Pudu language -*- lexical-binding: t; -*-

;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: languages
;; URL: https://github.com/chrismichaelps/pudu-lang

;;; Commentary:

;; Highlighting, comments, and indentation for `.pudu' files, and the `pudu lsp'
;; language server registered with eglot and lsp-mode.
;;
;;   (add-to-list 'load-path "/path/to/pudu-lang/editors/emacs")
;;   (require 'pudu-mode)
;;   (add-hook 'pudu-mode-hook #'eglot-ensure)   ; or #'lsp-deferred

;;; Code:

(defgroup pudu nil
  "Support for the Pudu language."
  :group 'languages
  :prefix "pudu-")

(defcustom pudu-indent-offset 2
  "Columns per indentation level."
  :type 'integer)

(defcustom pudu-command "pudu"
  "The `pudu' executable that serves `pudu lsp'."
  :type 'string)

(defconst pudu-keywords
  '("module" "import" "export" "as" "let" "var" "const" "mut" "fn" "async"
    "return" "if" "else" "match" "case" "for" "in" "while" "loop" "break"
    "continue" "type" "enum" "struct" "trait" "impl" "where" "await" "task"
    "spawn" "comptime" "macro" "unsafe" "with" "scope" "dynamic" "attribute"
    "derive" "derives" "template" "extends" "infer" "only" "without" "keyof"
    "typeof")
  "Reserved words.")

(defvar pudu-mode-syntax-table
  (let ((table (make-syntax-table)))
    (modify-syntax-entry ?/ ". 124b" table)
    (modify-syntax-entry ?* ". 23" table)
    (modify-syntax-entry ?\n "> b" table)
    (modify-syntax-entry ?_ "_" table)
    (modify-syntax-entry ?@ "_" table)
    (modify-syntax-entry ?' "\"" table)
    (modify-syntax-entry ?\" "\"" table)
    table)
  "Syntax table for `pudu-mode'.")

(defvar pudu-font-lock-keywords
  `((,(regexp-opt pudu-keywords 'symbols) . font-lock-keyword-face)
    (,(regexp-opt '("true" "false" "null") 'symbols) . font-lock-constant-face)
    ("\\_<fn\\s-+\\([a-z_][A-Za-z0-9_]*\\)" 1 font-lock-function-name-face)
    ("@[a-z_][A-Za-z0-9_]*" . font-lock-preprocessor-face)
    ("\\_<[A-Z][A-Z0-9_]+\\_>" . font-lock-constant-face)
    ("\\_<[A-Z][A-Za-z0-9_]*\\_>" . font-lock-type-face)
    ("\\_<[0-9][0-9_]*\\(?:\\.[0-9][0-9_]*\\)?\\(?:[eE][+-]?[0-9]+\\)?\\(?:d\\|f32\\|f64\\|[iu]\\(?:8\\|16\\|32\\|64\\|128\\)?\\)?\\_>"
     . font-lock-constant-face))
  "Highlighting for `pudu-mode'; semantic tokens from the server refine it.")

(defun pudu--syntactic-face (state)
  "The face for the string or comment described by STATE; `///' is documentation."
  (cond ((nth 3 state) 'font-lock-string-face)
        ((save-excursion (goto-char (nth 8 state)) (looking-at-p "///"))
         'font-lock-doc-face)
        (t 'font-lock-comment-face)))

(defun pudu-indent-line ()
  "Indent the current line one level per open bracket, less one for a closing line."
  (interactive)
  (let* ((depth (save-excursion (beginning-of-line) (car (syntax-ppss))))
         (closing (save-excursion (back-to-indentation) (looking-at-p "[])}]")))
         (target (* pudu-indent-offset (max 0 (if closing (1- depth) depth)))))
    (if (<= (current-column) (current-indentation))
        (indent-line-to target)
      (save-excursion (indent-line-to target)))))

(defvar pudu-imenu-generic-expression
  '(("Functions" "^\\s-*\\(?:export\\s-+\\)?\\(?:async\\s-+\\)?fn\\s-+\\([a-z_][A-Za-z0-9_]*\\)" 1)
    ("Types" "^\\s-*\\(?:export\\s-+\\)?\\(?:type\\|enum\\|struct\\|trait\\)\\s-+\\([A-Z][A-Za-z0-9_]*\\)" 1))
  "Declarations listed by `imenu'.")

;;;###autoload
(define-derived-mode pudu-mode prog-mode "Pudu"
  "Major mode for editing Pudu."
  :syntax-table pudu-mode-syntax-table
  (setq-local comment-start "// ")
  (setq-local comment-end "")
  (setq-local comment-start-skip "\\(?://+\\|/\\*+\\)\\s-*")
  (setq-local indent-tabs-mode nil)
  (setq-local indent-line-function #'pudu-indent-line)
  (setq-local electric-indent-chars (append "})]" electric-indent-chars))
  (setq-local imenu-generic-expression pudu-imenu-generic-expression)
  (setq-local font-lock-defaults
              '(pudu-font-lock-keywords nil nil nil nil
                (font-lock-syntactic-face-function . pudu--syntactic-face))))

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.pudu\\'" . pudu-mode))

(defun pudu--server-command (&optional _interactive)
  "The command that starts the Pudu language server."
  (list pudu-command "lsp"))

(defvar eglot-server-programs)
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(pudu-mode . pudu--server-command)))

(declare-function lsp-register-client "lsp-mode")
(declare-function make-lsp-client "lsp-mode")
(declare-function lsp-stdio-connection "lsp-mode")
(declare-function lsp-activate-on "lsp-mode")
(defvar lsp-language-id-configuration)
(with-eval-after-load 'lsp-mode
  (add-to-list 'lsp-language-id-configuration '(pudu-mode . "pudu"))
  (lsp-register-client
   (make-lsp-client :new-connection (lsp-stdio-connection #'pudu--server-command)
                    :activation-fn (lsp-activate-on "pudu")
                    :server-id 'pudu)))

(provide 'pudu-mode)
;;; pudu-mode.el ends here
