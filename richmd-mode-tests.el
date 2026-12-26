;;; richmd-mode-tests.el --- Test definitions for richmd-mode  -*- lexical-binding: t; -*-

;; Copyright (C) 2026  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
;; URL: https://github.com/conao3/richmd-mode.el

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; Test definitions for `richmd-mode'.


;;; Code:

(require 'cl-lib)
(require 'cort)
(require 'subr-x)
(require 'richmd-mode)

(defun richmd-mode-tests--faces-in (buf-content)
  "Return the set of richmd faces produced by `richmd-mode' over BUF-CONTENT."
  (with-temp-buffer
    (insert buf-content)
    (richmd-mode 1)
    (let (faces)
      (dolist (ov (overlays-in (point-min) (point-max)))
        (let ((face (overlay-get ov 'face)))
          (when (and face (symbolp face)
                     (string-prefix-p "richmd-mode-" (symbol-name face)))
            (cl-pushnew face faces))))
      (sort faces (lambda (a b) (string< (symbol-name a) (symbol-name b)))))))

(cort-deftest richmd-mode-heading-faces
  '((:equal '(richmd-mode-heading-1-face)
            (richmd-mode-tests--faces-in "# Hello\n"))
    (:equal '(richmd-mode-heading-2-face)
            (richmd-mode-tests--faces-in "## Hello\n"))
    (:equal '(richmd-mode-heading-6-face)
            (richmd-mode-tests--faces-in "###### Hello\n"))))

(cort-deftest richmd-mode-setext-headings
  '((:equal '(richmd-mode-heading-1-face richmd-mode-heading-rule-face)
            (richmd-mode-tests--faces-in "Hello\n=====\n"))
    (:equal '(richmd-mode-heading-2-face richmd-mode-heading-rule-face)
            (richmd-mode-tests--faces-in "Hello\n-----\n"))
    (:equal '(richmd-mode-hr-face)
            (richmd-mode-tests--faces-in "para\n\n---\n"))))

(cort-deftest richmd-mode-inline-faces
  '((:equal '(richmd-mode-bold-face)
            (richmd-mode-tests--faces-in "before **bold** after\n"))
    (:equal '(richmd-mode-italic-face)
            (richmd-mode-tests--faces-in "before *italic* after\n"))
    (:equal '(richmd-mode-strikethrough-face)
            (richmd-mode-tests--faces-in "before ~~gone~~ after\n"))
    (:equal '(richmd-mode-code-face)
            (richmd-mode-tests--faces-in "before `code` after\n"))
    (:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in "see [docs](https://example.com)\n"))
    (:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in "img ![alt](https://example.com/x.png)\n"))))

(cort-deftest richmd-mode-footnotes
  '((:equal '(richmd-mode-footnote-face)
            (richmd-mode-tests--faces-in
             "see[^1] this\n\n[^1]: a footnote\n"))))

(cort-deftest richmd-mode-alerts
  '((:equal '(richmd-mode-alert-note-bar-face
              richmd-mode-alert-note-face
              richmd-mode-quote-face)
            (richmd-mode-tests--faces-in "> [!NOTE]\n> Body line.\n"))
    (:equal '(richmd-mode-alert-caution-bar-face
              richmd-mode-alert-caution-face
              richmd-mode-quote-face)
            (richmd-mode-tests--faces-in "> [!CAUTION]\n> Body.\n"))
    (:equal '(richmd-mode-quote-bar-face richmd-mode-quote-face)
            (richmd-mode-tests--faces-in "> just a quote\n"))))

(cort-deftest richmd-mode-reference-link
  '((:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in
             "see [repo][r] for source\n\n[r]: https://example.com\n"))
    (:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in
             "the [docs][] are here\n\n[docs]: https://example.com\n"))
    (:equal nil
            (richmd-mode-tests--faces-in
             "no def for [missing][nope] here\n"))))

(cort-deftest richmd-mode-autolink
  '((:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in "see <https://example.com>\n"))
    (:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in "mail <foo@example.com>\n"))
    (:equal '(richmd-mode-link-face)
            (richmd-mode-tests--faces-in "visit https://example.com today\n"))
    (:equal '(richmd-mode-code-block-face)
            (richmd-mode-tests--faces-in "```\nhttps://example.com\n```\n"))))

(cort-deftest richmd-mode-image-not-link
  '((:= 1
        (with-temp-buffer
          (insert "see ![alt](https://example.com/x.png)\n")
          (richmd-mode 1)
          (length (cl-remove-if-not
                   (lambda (ov) (eq (overlay-get ov 'face)
                                    'richmd-mode-link-face))
                   (overlays-in (point-min) (point-max))))))))

(cort-deftest richmd-mode-adjacent-italic
  '((:= 2
        (with-temp-buffer
          (insert "*a* *b*\n")
          (richmd-mode 1)
          (length (cl-remove-if-not
                   (lambda (ov)
                     (eq (overlay-get ov 'face) 'richmd-mode-italic-face))
                   (overlays-in (point-min) (point-max))))))))

(cort-deftest richmd-mode-intraword-underscore
  '((:equal nil
            (richmd-mode-tests--faces-in "snake_case_name\n"))
    (:equal nil
            (richmd-mode-tests--faces-in "foo_bar_baz path/to_some_file\n"))
    (:equal '(richmd-mode-italic-face)
            (richmd-mode-tests--faces-in "a _real italic_ word\n"))
    (:equal '(richmd-mode-italic-face)
            (richmd-mode-tests--faces-in "(_paren_) and *star* too\n"))))

(cort-deftest richmd-mode-code-block-faces
  '((:equal '(richmd-mode-code-block-face)
            (richmd-mode-tests--faces-in "```\nfoo\n```\n"))
    (:equal '(richmd-mode-code-block-face)
            (richmd-mode-tests--faces-in "paragraph\n\n    code line\n    more code\n"))
    (:equal '(richmd-mode-list-bullet-face)
            (richmd-mode-tests--faces-in "- item\n    not code, list cont\n"))))

(cort-deftest richmd-mode-list-bullet-display
  '((:equal (concat (make-string richmd-mode-list-bullet-indent ?\s)
                    (car richmd-mode-list-bullets))
            (with-temp-buffer
              (insert "- item\n")
              (richmd-mode 1)
              (let (display)
                (dolist (ov (overlays-in (point-min) (point-max)))
                  (let ((d (overlay-get ov 'display)))
                    (when (stringp d) (setq display d))))
                display)))))

(defun richmd-mode-tests--marker-invisibility ()
  "Return the sorted list of `invisible' values of marker overlays."
  (let (vals)
    (dolist (ov (overlays-in (point-min) (point-max)))
      (when (overlay-get ov 'richmd-mode-marker)
        (push (overlay-get ov 'invisible) vals)))
    (sort vals (lambda (a b) (string< (format "%s" a) (format "%s" b))))))

(cort-deftest richmd-mode-reveal-at-point
  '((:equal '(nil nil)
            (with-temp-buffer
              (insert "x **bold** y\n")
              (let ((richmd-mode-reveal-markup t))
                (richmd-mode 1)
                (goto-char 6)
                (richmd-mode--reveal-at-point))
              (richmd-mode-tests--marker-invisibility)))
    (:equal '(richmd-mode richmd-mode)
            (with-temp-buffer
              (insert "x **bold** y\n")
              (let ((richmd-mode-reveal-markup t))
                (richmd-mode 1)
                (goto-char 6)
                (richmd-mode--reveal-at-point)
                (goto-char (point-max))
                (richmd-mode--reveal-at-point))
              (richmd-mode-tests--marker-invisibility)))
    (:equal '(richmd-mode richmd-mode)
            (with-temp-buffer
              (insert "x **bold** y\n")
              (let ((richmd-mode-reveal-markup (default-value 'richmd-mode-reveal-markup)))
                (richmd-mode 1)
                (goto-char 6)
                (richmd-mode--reveal-at-point)
                (richmd-mode-tests--marker-invisibility))))))

(defun richmd-mode-tests--table-displays (content)
  "Reconstruct the visual rendering of the first table in CONTENT.
Walks the table region buffer-position by buffer-position, emitting
each overlay's `before-string', then the overlay's `display' (or
the raw buffer char when no display is set, or skipping the char
when an `invisible' overlay covers it), then any `after-string'.
The result is split by newline so the test can assert against a
list of visual rows."
  (with-temp-buffer
    (insert content)
    (richmd-mode 1)
    (let ((table (cl-find-if (lambda (ov) (overlay-get ov 'richmd-mode-table))
                             richmd-mode--overlays)))
      (when table
        (let* ((rbeg (overlay-start table))
               (end (overlay-end table))
               (rend (if (eq (char-before end) ?\n) (1- end) end))
               (parts "")
               (pos rbeg))
          (while (< pos rend)
            (dolist (ov (overlays-at pos))
              (when (and (= (overlay-start ov) pos)
                         (overlay-get ov 'before-string))
                (setq parts (concat parts (overlay-get ov 'before-string)))))
            (let ((d-ov (cl-find-if (lambda (o) (overlay-get o 'display))
                                    (overlays-at pos))))
              (cond
               (d-ov
                (setq parts (concat parts (overlay-get d-ov 'display)))
                (setq pos (overlay-end d-ov)))
               ((cl-some (lambda (o)
                           (eq (overlay-get o 'invisible) 'richmd-mode))
                         (overlays-at pos))
                (setq pos (1+ pos)))
               (t
                (setq parts (concat parts (char-to-string (char-after pos))))
                (setq pos (1+ pos)))))
            (dolist (ov (overlays-in (max (1- pos) rbeg) pos))
              (when (and (= (overlay-end ov) pos)
                         (overlay-get ov 'after-string))
                (setq parts (concat parts (overlay-get ov 'after-string))))))
          (split-string parts "\n"))))))

(cort-deftest richmd-mode-table-render
  '((:equal '("┏━━━━━━━━━┳━━━━━━━┓"
              "┃  Name   ┃  Age  ┃"
              "┣━━━━━━━━━╋━━━━━━━┫"
              "┃  Alice  ┃  30   ┃"
              "┗━━━━━━━━━┻━━━━━━━┛")
            (richmd-mode-tests--table-displays
             "| Name | Age |\n| --- | --- |\n| Alice | 30 |\n"))
    (:equal '("┏━━━━━━━┓"
              "┃    n  ┃"
              "┣━━━━━━━┫"
              "┃  100  ┃"
              "┗━━━━━━━┛")
            (richmd-mode-tests--table-displays
             "| n |\n| --: |\n| 100 |\n"))
    (:equal nil
            (richmd-mode-tests--table-displays
             "this | is not | a table\n"))))

(cort-deftest richmd-mode-table-ragged-rows
  '((:equal '("┏━━━━━━━┳━━━━━━┓"
              "┃  Key  ┃  ID  ┃"
              "┣━━━━━━━╋━━━━━━┫"
              "┃       ┃   1  ┃"
              "┃  a    ┃      ┃"
              "┃  b    ┃  23  ┃"
              "┗━━━━━━━┻━━━━━━┛")
            (richmd-mode-tests--table-displays
             "| Key | ID |\n| --- | --: |\n|| 1 |  \n| a\n| b | 23 | ignored |"))
    (:equal '("┏━━━━━┓" "┃  h  ┃" "┣━━━━━┫" "┗━━━━━┛")
            (richmd-mode-tests--table-displays "| h |\n| --- |"))
    (:equal nil
            (richmd-mode-tests--table-displays "| a | b |\n| --- |\n| c |"))
    (:equal '(5 0 0 0)
            (with-temp-buffer
              (insert "Prose\n\n| a |\n| - |\n| b |\n")
              (let ((richmd-mode-line-spacing 5))
                (richmd-mode 1))
              (goto-char (point-min))
              (let (spacing)
                (while (search-forward "\n" nil t)
                  (push (get-char-property (1- (point)) 'line-spacing) spacing))
                (cdr (nreverse spacing)))))))

(cort-deftest richmd-mode-prose-soft-breaks
  '((:equal '((1 . " ") (5 . " ") (15 . " "))
            (with-temp-buffer
              (insert "First line\n second line\n\n# Heading\n"
                      "One line\nsecond line  \nthird line\\\nfourth line\n"
                      "- list\n> quote\n\n"
                      "Ordinary prose before a heading\nSetext\n---\n"
                      "After setext\nsecond line\n\n"
                      "Name | Role\n--- | ---\nSomeone | Editor\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (let (breaks)
                (while (search-forward "\n" nil t)
                  (let ((display (get-char-property (1- (point)) 'display)))
                    (when (equal display " ")
                      (push (cons (1- (line-number-at-pos)) display) breaks))))
                (nreverse breaks))))))

(cort-deftest richmd-mode-heading-rule-cursor
  '((:equal '(nil t nil)
            (with-temp-buffer
              (insert "# Heading\n\nBody\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (let ((eol (line-end-position)))
                (mapcar (lambda (offset)
                          (get-pos-property (+ eol offset) 'cursor-intangible))
                        '(0 1 2)))))))

(cort-deftest richmd-mode-untagged-fence-margin
  '((:equal "  "
            (with-temp-buffer
              (insert "```\nfirst\nsecond\n```\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (forward-line 1)
              (get-char-property (point) 'before-string)))))

(cort-deftest richmd-mode-spaced-nested-blockquote
  '((:equal '(richmd-mode-quote-bar-face nil richmd-mode-quote-bar-face)
            (with-temp-buffer
              (insert "> > Quote\n")
              (richmd-mode 1)
              (let ((bars (get-char-property (point-min) 'display)))
                (mapcar (lambda (pos) (get-text-property pos 'face bars))
                        '(0 2 3)))))))

(cort-deftest richmd-mode-restores-buffer-state
  '((:equal '(t t t (other (richmd-mode . t)) 7 t)
            (with-temp-buffer
              (insert "# Heading\n\n- list item\n")
              (setq-local buffer-invisibility-spec '(other (richmd-mode . t)))
              (setq-local line-spacing 7)
              (visual-line-mode 1)
              (add-text-properties (point-min) (point-max)
                                   '(wrap-prefix "  " line-height t line-spacing 9
                                     cursor-intangible sample rear-nonsticky (face)))
              (let ((original (buffer-string))
                    (foreign (make-overlay (point-min) (point-max))))
                (richmd-mode 1)
                (richmd-mode 1)
                (narrow-to-region 12 (point-max))
                (richmd-mode-fontify-buffer)
                (richmd-mode -1)
                (widen)
                (list (equal-including-properties original (buffer-string))
                      (equal (overlays-in (point-min) (point-max)) (list foreign))
                      (null richmd-mode--overlays)
                      buffer-invisibility-spec line-spacing visual-line-mode))))
    (:equal '(t nil)
            (with-temp-buffer
              (insert "- list item\n")
              (setq-local buffer-invisibility-spec t)
              (richmd-mode 1)
              (richmd-mode 1)
              (richmd-mode -1)
              (list buffer-invisibility-spec visual-line-mode)))
    (:equal '(other)
            (with-temp-buffer
              (setq-local buffer-invisibility-spec '(other))
              (richmd-mode 1)
              (richmd-mode -1)
              buffer-invisibility-spec))
    (:equal nil
            (with-temp-buffer
              (insert "# Heading\n\n- list item\n")
              (richmd-mode 1)
              (fundamental-mode)
              (overlays-in (point-min) (point-max))))))

(cort-deftest richmd-mode-keeps-native-edit-positions
  '((:equal '(nil nil nil nil nil)
            (with-temp-buffer
              (insert "# Title\n\n**bold** [link](https://example.org) text[^note]\n"
                      "\n[^note]: one\n")
              (richmd-mode 1)
              (mapcar (lambda (needle)
                        (goto-char (point-min))
                        (search-forward needle)
                        (get-char-property (1- (point)) 'display))
                      '("Title" "bold" "link" "text[^note" "\n[^note"))))
    (:equal "x **boXld** y\n"
            (with-temp-buffer
              (insert "x **bold** y\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "bo")
              (insert "X")
              (richmd-mode-fontify-buffer)
              (buffer-string)))
    (:equal nil
            (with-temp-buffer
              (insert "Paragraph\n\nNext paragraph\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (forward-line 1)
              (get-char-property (point) 'line-height)))))

(cort-deftest richmd-mode-markdown-edge-cases
  '((:equal '(richmd-mode-code-face)
            (richmd-mode-tests--faces-in "``**literal** and ` text``\n"))
    (:equal nil
            (richmd-mode-tests--faces-in "\\*literal\\* and ** spaces **\n"))
    (:equal '(richmd-mode-bold-face richmd-mode-italic-face)
            (richmd-mode-tests--faces-in "__bold__ and *italic*\n"))
    (:equal '(richmd-mode-bold-face richmd-mode-italic-face)
            (with-temp-buffer
              (insert "***both***\n")
              (richmd-mode 1)
              (get-char-property 4 'face)))
    (:equal '(richmd-mode-code-block-face richmd-mode-code-block-lang-face)
            (richmd-mode-tests--faces-in "~~~text\n**literal**\n~~~\n"))
    (:equal '(richmd-mode-code-block-face)
            (richmd-mode-tests--faces-in "````\n```\n**literal**\n"))
    (:equal '(richmd-mode-ordered-marker-face)
            (richmd-mode-tests--faces-in "1) Item\n"))
    (:equal '(richmd-mode-hr-face)
            (richmd-mode-tests--faces-in "* * *\n"))
    (:equal '(space :align-to right)
            (with-temp-buffer
              (insert "---\n")
              (richmd-mode 1)
              (get-char-property (point-min) 'display)))
    (:equal 'richmd-mode
            (with-temp-buffer
              (insert "# Title ###\n")
              (richmd-mode 1)
              (get-char-property 10 'invisible)))
    (:equal "https://example.org/a_(b)"
            (with-temp-buffer
              (insert "[label](https://example.org/a_(b) \"A title\")\n")
              (richmd-mode 1)
              (get-char-property 2 'help-echo)))
    (:equal 'richmd-mode-footnote-face
            (with-temp-buffer
              (insert "[^note]: one\n")
              (richmd-mode 1)
              (get-char-property 4 'face)))))

(cort-deftest richmd-mode-table-without-outer-pipes
  '((:equal '("┏━━━━━━┳━━━━━━━━━┓"
              "┃  A   ┃  B      ┃"
              "┣━━━━━━╋━━━━━━━━━┫"
              "┃  XX  ┃  x | y  ┃"
              "┗━━━━━━┻━━━━━━━━━┛")
            (richmd-mode-tests--table-displays
             "A | B\n-- | --\nXX | x \\| y\n"))))

(cort-deftest richmd-mode-table-renders-inline-text
  '((:equal '("┏━━━━━━━━┳━━━━━━━━━━┓"
              "┃  A     ┃  B       ┃"
              "┣━━━━━━━━╋━━━━━━━━━━┫"
              "┃  bold  ┃  x code  ┃"
              "┃  a|b   ┃  italic  ┃"
              "┗━━━━━━━━┻━━━━━━━━━━┛")
            (richmd-mode-tests--table-displays
             "A | B\n-- | --\n**bold** | [x](url) `code`\n`a\\|b` | _italic_\n"))
    (:equal '(nil "https://example.org" "")
            (with-temp-buffer
              (insert "| A | B |\n| - | - |\n| **bold** | [link][doc] |\n\n"
                      "[doc]: https://example.org\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "bold")
              (let ((display (get-char-property (- (point) 2) 'display))
                    (delimiter (get-char-property (point) 'display)))
                (search-forward "link")
                (list display (get-char-property (1- (point)) 'help-echo) delimiter))))
    (:equal nil
            (with-temp-buffer
              (insert "A | B\n-- | --\n**left | right**\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "left")
              (get-char-property (1- (point)) 'richmd-mode-inline-markers)))
    (:equal '("┏━━━━━┳━━━━━┓" "┃  A  ┃  B  ┃" "┣━━━━━╋━━━━━┫"
              "┃  x  ┃  y  ┃" "┗━━━━━┻━━━━━┛")
            (richmd-mode-tests--table-displays "A | B\n-- | --\nx | y\n\n`unclosed\n\n`\n"))))

(defun richmd-mode-tests--select (content)
  "Insert CONTENT and mark the section delimited by braces."
  (insert content)
  (goto-char (point-min))
  (search-forward "{")
  (delete-char -1)
  (let ((beg (point)))
    (search-forward "}")
    (delete-char -1)
    (set-mark beg)
    (setq-local transient-mark-mode t)
    (activate-mark)))

(defun richmd-mode-tests--cut (content)
  "Cut the marked part of CONTENT and return the buffer and cut text."
  (with-temp-buffer
    (richmd-mode-tests--select content)
    (richmd-mode 1)
    (let ((cut (funcall region-extract-function 'delete)))
      (list (buffer-string) cut))))

(defun richmd-mode-tests--replace (content)
  "Replace the selection in CONTENT and return the edited and undone text."
  (with-temp-buffer
    (richmd-mode-tests--select content)
    (richmd-mode 1)
    (buffer-enable-undo)
    (let ((this-command 'yank))
      (funcall region-extract-function 'delete-only)
      (undo-boundary)
      (insert "X")
      (richmd-mode--finish-selection-edit)
      (let ((after (buffer-string)))
        (primitive-undo 1 buffer-undo-list)
        (list after (buffer-string))))))

(cort-deftest richmd-mode-keeps-formatting-at-selection-edges
  '((:equal '("**bo**_alic_ text" "**ld** and _it_")
            (richmd-mode-tests--cut "**bo{ld** and _it}alic_ text"))
    (:equal '("**bold**_alic_" " plus _it_")
            (richmd-mode-tests--cut "**bold{** plus _it}alic_"))
    (:equal '("**bo**_italic_" "**ld** plus ")
            (richmd-mode-tests--cut "**bo{ld** plus _}italic_"))
    (:equal '("[li](url)**ld** text" "[nk](url) and **bo**")
            (richmd-mode-tests--cut "[li{nk](url) and **bo}ld** text"))
    (:equal '("before  after" "**bold**")
            (richmd-mode-tests--cut "before **{bold}** after"))
    (:equal '("**stding**" "**art** xx **en**")
            (richmd-mode-tests--cut "**st{art** xx **en}ding**"))
    (:equal '("**bo**_alic_" "**ld** xx *it*")
            (richmd-mode-tests--cut "**bo{ld** xx *it}alic*"))
    (:equal '("*bo*xt" "_ld_ xx te")
            (richmd-mode-tests--cut "_bo{ld_ xx te}xt"))
    (:equal '("te*ld*" "xt xx _bo_")
            (richmd-mode-tests--cut "te{xt xx _bo}ld_"))
    (:equal '("**a _i_**[bel](url)" "**_talic_ rest** x [la](url)")
            (richmd-mode-tests--cut "**a _i{talic_ rest** x [la}bel](url)"))
    (:equal '("**af**" "b _cd_ e")
            (richmd-mode-tests--cut "**a{b _cd_ e}f**"))
    (:equal '("**boX**_alic_ text" "**bold** and _italic_ text")
            (richmd-mode-tests--replace "**bo{ld** and _it}alic_ text"))
    (:equal '("one X three" "one two three")
            (richmd-mode-tests--replace "one {two} three"))
    (:equal '(t nil nil)
            (with-temp-buffer
              (let ((original region-extract-function)
                    (delete-selection-mode nil))
                (richmd-mode 1)
                (richmd-mode -1)
                (list (eq original region-extract-function) delete-selection-mode
                      (local-variable-p 'region-extract-function)))))))

(cort-deftest richmd-mode-multiline-inlines
  '((:equal '(richmd-mode-bold-face)
            (richmd-mode-tests--faces-in "**bold\ncontinues**\n"))
    (:equal nil
            (richmd-mode-tests--faces-in "**literal\n\nstill literal**\n"))
    (:equal '(richmd-mode-code-face " ")
            (with-temp-buffer
              (insert "See ` **literal**\ncode ` here\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "\n")
              (list (get-char-property (point) 'face)
                    (get-char-property (1- (point)) 'display))))
    (:equal nil
            (richmd-mode-tests--faces-in "`literal\n\nstill literal`\n"))))

(cort-deftest richmd-mode-toggle-clears-overlays
  '((:= 0
        (with-temp-buffer
          (insert "# Heading\n\n**bold** text and `code`.\n")
          (richmd-mode 1)
          (richmd-mode -1)
          (length (cl-remove-if-not
                   (lambda (ov) (overlay-get ov 'richmd-mode))
                   (overlays-in (point-min) (point-max))))))))

(defun richmd-mode-tests--property-at (text property)
  "Return PROPERTY at the first occurrence of TEXT in the current buffer."
  (save-excursion
    (goto-char (point-min))
    (search-forward text)
    (get-char-property (- (point) (length text)) property)))

(cort-deftest richmd-mode-frontmatter
  '((:equal '(richmd-mode-code-block-face richmd-mode-heading-1-face richmd-mode-hr-face)
            (with-temp-buffer
              (insert "---\n# Metadata\n\nname: **literal**\n---\n# Heading\n\n***\n")
              (richmd-mode 1)
              (mapcar (lambda (text) (richmd-mode-tests--property-at text 'face))
                      '("**literal**" "Heading" "***"))))
    (:equal '(richmd-mode-heading-2-face richmd-mode-heading-rule-face richmd-mode-hr-face)
            (richmd-mode-tests--faces-in "---\nA normal heading\n---\n"))
    (:equal '(richmd-mode-hr-face)
            (richmd-mode-tests--faces-in "---\nname: unfinished"))))

(cort-deftest richmd-mode-heading-rules-without-blank-lines
  '((:equal '(richmd-mode-bold-face richmd-mode-code-face richmd-mode-link-face nil t t)
            (with-temp-buffer
              (insert "# **strong** and `code`\n#not-heading\n## [docs](url)")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "strong" 'face)
                    (richmd-mode-tests--property-at "code" 'face)
                    (richmd-mode-tests--property-at "docs" 'face)
                    (richmd-mode-tests--property-at "#not-heading" 'face)
                    (save-excursion
                      (goto-char (point-min))
                      (string-prefix-p "\n" (get-char-property (line-end-position)
                                                               'before-string)))
                    (cl-some (lambda (ov) (equal (overlay-get ov 'after-string) "\n "))
                             (overlays-in (point-max) (point-max))))))))

(cort-deftest richmd-mode-nested-inline-objects
  '((:equal '(richmd-mode-bold-face richmd-mode-code-face richmd-mode-italic-face
              richmd-mode-link-face richmd-mode-strikethrough-face)
            (richmd-mode-tests--faces-in
             (concat "日本語**bold _italic_** 日本語*斜体* 東京_生_ "
                     "[**label**](url) [`literal`](url) ~~strike **bold**~~")))
    (:equal nil (richmd-mode-tests--faces-in "東京_生_を含む"))
    (:equal '(richmd-mode-code-face richmd-mode-link-face)
            (richmd-mode-tests--faces-in
             "[`label`](<relative path> 'a `title`')"))
    (:equal '("relative path" "url" "url" "https://example.com" "https://example.com/a_(b)")
            (with-temp-buffer
              (insert "[One](<relative path> 'a title') [Two](url (A title)) "
                      "[Three](url \"a \\\"quoted\\\" title\") "
                      "(https://example.com). https://example.com/a_(b)。")
              (richmd-mode 1)
              (mapcar (lambda (text) (richmd-mode-tests--property-at text 'help-echo))
                      '("One" "Two" "Three" "https://example.com)." "https://example.com/a_(b)"))))
    (:equal '(nil nil nil richmd-mode-bold-face)
            (with-temp-buffer
              (insert "A <!-- **comment** and `ticks` --> "
                      "<kbd title='https://example.com'>Enter</kbd><br> **visible**")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "comment" 'face)
                    (richmd-mode-tests--property-at "ticks" 'face)
                    (richmd-mode-tests--property-at "https://example.com" 'help-echo)
                    (richmd-mode-tests--property-at "visible" 'face))))
    (:equal '(richmd-mode-code-face richmd-mode-heading-2-face)
            (richmd-mode-tests--faces-in
             "`<!-- inline literal -->`\n\n<!--\n# Hidden\n```\n-->\n## Visible"))))

(cort-deftest richmd-mode-container-content
  '((:equal '(richmd-mode-heading-3-face "☑" richmd-mode-code-block-face
              richmd-mode-code-block-lang-face richmd-mode-bold-face)
            (with-temp-buffer
              (insert "> [!note]\n>\n> > ### Heading\n> > 1) [X] Task\n"
                      "> > ```c++\n> > **inside**\n> > ```\n\n"
                      "**outside**")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "Heading" 'face)
                    (richmd-mode-tests--property-at "[X]" 'display)
                    (richmd-mode-tests--property-at "inside" 'face)
                    (richmd-mode-tests--property-at "c++" 'face)
                    (richmd-mode-tests--property-at "outside" 'face))))
    (:equal '(richmd-mode-bold-face richmd-mode-code-block-lang-face richmd-mode-code-block-face)
            (with-temp-buffer
              (insert "- First item\n\n  **second paragraph**\n\n"
                      "  ```tsx\n  **still typing**")
              (richmd-mode 1)
              (mapcar (lambda (text) (richmd-mode-tests--property-at text 'face))
                      '("second paragraph" "tsx" "still typing"))))
    (:equal '(richmd-mode-code-block-face richmd-mode-bold-face)
            (with-temp-buffer
              (insert "- Item\n\n      **indented code**\n\n  **continuation**")
              (richmd-mode 1)
              (mapcar (lambda (text) (richmd-mode-tests--property-at text 'face))
                      '("indented code" "continuation"))))
    (:equal '(richmd-mode-bold-face richmd-mode-code-block-face 8)
            (with-temp-buffer
              (setq-local tab-width 8)
              (insert "- Item\n\n\t**continuation**\n\n\t\t**indented code**")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "continuation" 'face)
                    (richmd-mode-tests--property-at "indented code" 'face)
                    tab-width)))
    (:equal '(richmd-mode-bold-face richmd-mode-italic-face)
            (with-temp-buffer
              (insert "[^ref]: Definition\n"
                      "    first **continuation**\n\n"
                      "    _another paragraph_\n\n"
                      "- See [^ref]\n> See [^ref]\n\n"
                      "| Ref |\n| --- |\n| [^ref] |")
              (richmd-mode 1)
              (mapcar (lambda (text) (richmd-mode-tests--property-at text 'face))
                      '("continuation" "another paragraph"))))
    (:equal '("      " "      ")
            (with-temp-buffer
              (insert "- Item\n\n  Continuation\n")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "Item" 'wrap-prefix)
                    (richmd-mode-tests--property-at "Continuation" 'wrap-prefix))))))

(cort-deftest richmd-mode-table-boundaries
  '((:equal '("┏━━━━━━━┓" "┃  One  ┃" "┣━━━━━━━┫" "┃  a|b  ┃" "┗━━━━━━━┛")
            (richmd-mode-tests--table-displays "One\n| --- |\n| `a\\|b` |"))
    (:equal '("┏━━━━┓" "┃    ┃" "┣━━━━┫" "┃    ┃" "┗━━━━┛")
            (richmd-mode-tests--table-displays "||\n| --- |\n||"))
    (:equal '("┏━━━━━━┳━━━━━━┓" "┃  a   ┃  b   ┃" "┣━━━━━━╋━━━━━━┫"
              "┃  `x  ┃  y`  ┃" "┗━━━━━━┻━━━━━━┛")
            (richmd-mode-tests--table-displays "| a | b |\n| --- | --- |\n| `x|y` |"))
    (:equal nil (richmd-mode-tests--table-displays "# ATX | heading\n--- | ---\n"))
    (:equal '("┏━━━━━┓" "┃  a  ┃" "┣━━━━━┫" "┗━━━━━┛")
            (richmd-mode-tests--table-displays "| a |\n| --- |\n#"))))

(cort-deftest richmd-mode-live-refresh
  '((:equal '(t t t t)
            (with-temp-buffer
              (text-mode)
              (buffer-enable-undo)
              (insert "| h |\n| --- |\n| text |")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "text")
              (insert "表")
              (let ((position (point)) (original (buffer-string)))
                (save-restriction
                  (narrow-to-region (- position 3) position)
                  (richmd-mode-fontify-buffer))
                (let ((same (and (= (point) position) (equal original (buffer-string))))
                      (rendered (richmd-mode-tests--property-at "text表" 'richmd-mode-table)))
                  (goto-char (point-min))
                  (forward-line 1)
                  (delete-region (point) (line-end-position))
                  (richmd-mode-fontify-buffer)
                  (let ((cleared (not (richmd-mode-tests--property-at "text表" 'richmd-mode-table))))
                    (richmd-mode -1)
                    (list same rendered cleared
                          (and (null richmd-mode--refresh-timer)
                               (null (overlays-in (point-min) (point-max)))
                               (not (text-properties-at (point-min))))))))))))

(cort-deftest richmd-mode-open-links
  '((:equal '(("https://example.org/inline" "https://example.org/ref"
               "https://example.org/ref" "https://example.org/angle"
               "mailto:user@example.org" "https://example.org/bare")
              "/tmp/richmd/docs/guide one.md" nil richmd-mode--mouse-open richmd-mode--mouse-open)
            (with-temp-buffer
              (insert "[inline](https://example.org/inline) [reference][id] [id][]\n"
                      "<https://example.org/angle> <user@example.org> https://example.org/bare.\n"
                      "[local](docs/guide%20one.md)\n\n[id]: https://example.org/ref\n")
              (setq buffer-file-name "/tmp/richmd/note.md")
              (let (urls file)
                (cl-letf (((symbol-function 'browse-url) (lambda (url) (push url urls)))
                          ((symbol-function 'find-file) (lambda (name) (setq file name))))
                  (richmd-mode 1)
                  (goto-char (point-min))
                  (dolist (label '("inline]" "reference]" "[id][]" "/angle" "@example.org"
                                   "/bare" "local]"))
                    (search-forward label)
                    (goto-char (+ (match-beginning 0) 2))
                    (call-interactively (key-binding (kbd "C-c C-o")))))
                (let ((map (richmd-mode-tests--property-at "inline" 'keymap)))
                  (list (nreverse urls) file (lookup-key map [mouse-1])
                        (lookup-key map [C-mouse-1]) (lookup-key map [mouse-2]))))))))

(cort-deftest richmd-mode-jump-to-footnote
  '((:equal '(5 t t)
            (with-temp-buffer
              (insert "Text [^note].\n\n~~~\n[^note]: literal\n~~~\n  [^note]: definition")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "^note")
              (let ((start (1- (point))))
                (goto-char start)
                (richmd-mode-open-at-point)
                (list (count-lines (point-min) (line-beginning-position))
                      (looking-at-p "\\[\\^note\\]: definition")
                      (= (mark t) start)))))
    (:equal t
            (with-temp-buffer
              (insert "Missing [^none]")
              (richmd-mode 1)
              (goto-char 12)
              (condition-case nil
                  (progn (richmd-mode-open-at-point) nil)
                (user-error t))))))

(cort-deftest richmd-mode-toggle-tasks
  '((:equal '("- [x] new\n> > 1) [ ] done\n" t "☑" "☐"
              richmd-mode--mouse-toggle-checkbox nil)
            (with-temp-buffer
              (insert "- [ ] new\n> > 1) [X] done\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "new")
              (let ((start (point)))
                (call-interactively (key-binding (kbd "C-c C-c")))
                (let ((same-point (= start (point))))
                  (forward-line 1)
                  (richmd-mode-toggle-checkbox)
                  (list (buffer-substring-no-properties (point-min) (point-max))
                        same-point
                        (richmd-mode-tests--property-at "[x]" 'display)
                        (richmd-mode-tests--property-at "[ ]" 'display)
                        (lookup-key (richmd-mode-tests--property-at "[x]" 'keymap) [mouse-1])
                        (richmd-mode-tests--property-at "new" 'keymap))))))
    (:equal '(t t)
            (with-temp-buffer
              (insert "Plain [ ] text\n\n~~~\n- [ ] code\n~~~\n")
              (richmd-mode 1)
              (cl-loop for line in '(1 4) collect
                       (progn
                         (goto-char (point-min))
                         (forward-line (1- line))
                         (condition-case nil
                             (progn (richmd-mode-toggle-checkbox) nil)
                           (user-error t))))))))

(cort-deftest richmd-mode-list-wrap-and-cleanup
  '((:equal '("      " "      " "    " "    " " " " " nil t)
            (with-temp-buffer
              (insert "- Item\n  continuation\n\n- [ ] Task\n  task continuation\n")
              (put-text-property 3 5 'wrap-prefix "original")
              (let ((original (buffer-string)))
                (set-buffer-modified-p nil)
                (display-line-numbers-mode 1)
                (richmd-mode 1)
                (let ((properties
                       (list (get-text-property 3 'wrap-prefix)
                             (richmd-mode-tests--property-at "continuation" 'wrap-prefix)
                             (richmd-mode-tests--property-at "Task" 'wrap-prefix)
                             (richmd-mode-tests--property-at "task continuation" 'wrap-prefix)
                             (richmd-mode-tests--property-at "\n  continuation" 'display)
                             (richmd-mode-tests--property-at "\n  task continuation" 'display)
                             (buffer-modified-p)))
                      (copy (filter-buffer-substring (point-min) (point-max))))
                  (richmd-mode-fontify-buffer)
                  (save-restriction
                    (narrow-to-region 3 5)
                    (richmd-mode -1))
                  (append properties
                          (list (and (equal-including-properties original copy)
                                     (equal-including-properties original (buffer-string))
                                     (not (overlays-in (point-min) (point-max)))
                                     (not (local-variable-p 'filter-buffer-substring-function)))))))))))

(defun richmd-mode-tests--syntax-has-block-face (key)
  "Return non-nil if KEY has syntax color on top of the code block face."
  (goto-char (point-min))
  (search-forward key)
  (let ((pos (match-beginning 0)))
    (and (consp (get-char-property pos 'face))
         (cl-some (lambda (ov) (eq (overlay-get ov 'face) 'richmd-mode-code-block-face))
                  (overlays-at pos))
         t)))

(cort-deftest richmd-mode-code-syntax
  '((:equal '(t t t richmd-mode-code-block-face t)
            (with-temp-buffer
              (insert "~~~elisp extra\n(defun foo () \"hello\")\n~~~\n\n"
                      "> ~~~emacs-lisp\n> (defun bar () \"quoted\")\n> ~~~\n\n"
                      "~~~unknown-tag\nordinary\n~~~\n")
              (let ((original (buffer-string)))
                (let ((foreground (face-attribute 'font-lock-string-face :foreground)))
                  (unwind-protect
                      (progn
                        (set-face-foreground 'font-lock-string-face "#123456")
                        (richmd-mode 1))
                    (set-face-attribute 'font-lock-string-face nil :foreground foreground)))
                (let ((faces (list (richmd-mode-tests--syntax-has-block-face "defun foo")
                                   (richmd-mode-tests--syntax-has-block-face "defun bar")
                                   (richmd-mode-tests--syntax-has-block-face "\"quoted\"")
                                   (richmd-mode-tests--property-at "ordinary" 'face))))
                  (richmd-mode -1)
                  (append faces (list (and (equal-including-properties original (buffer-string))
                                           (not (overlays-in (point-min) (point-max)))
                                           (null richmd-mode--code-cache))))))))
    (:equal '(richmd-mode-code-block-face richmd-mode-code-block-face)
            (with-temp-buffer
              (insert "~~~elisp\n(defun foo () \"hello\")\n~~~")
              (let ((richmd-mode-fontify-code-blocks nil))
                (richmd-mode 1))
              (let ((disabled (richmd-mode-tests--property-at "defun" 'face)))
                (cl-letf (((symbol-function 'emacs-lisp-mode)
                           (lambda () (error "Fontification failed"))))
                  (richmd-mode-fontify-buffer))
                (list disabled (richmd-mode-tests--property-at "defun" 'face)))))))

(cort-deftest richmd-mode-inline-html
  '((:equal '(richmd-mode-kbd-face nil "\n" "\n" "\n" nil nil nil t)
            (with-temp-buffer
              (insert "Press <kbd>Enter</kbd><br>One<br/>Two<br />Three.\n"
                      "\\<br> `literal <br>`\n\n~~~\n<kbd>F1</kbd><br/>\n~~~\n")
              (let ((original (buffer-string)))
                (richmd-mode 1)
                (let ((props (list (richmd-mode-tests--property-at "Enter" 'face)
                                   (richmd-mode-tests--property-at "Enter" 'display)
                                   (richmd-mode-tests--property-at "<br>One" 'display)
                                   (richmd-mode-tests--property-at "<br/>Two" 'display)
                                   (richmd-mode-tests--property-at "<br />Three" 'display)
                                   (richmd-mode-tests--property-at "br> " 'display)
                                   (richmd-mode-tests--property-at "<br>`" 'display)
                                   (richmd-mode-tests--property-at "<br/>\n" 'display))))
                  (richmd-mode -1)
                  (append props (list (and (equal-including-properties original (buffer-string))
                                           (not (overlays-in (point-min) (point-max))))))))))))


(cort-deftest richmd-mode-heading-navigation
  '((:equal '("Setext" "Quoted" "First" "Last" t)
            (with-temp-buffer
              (insert "# First\n\n~~~\n# Not a heading\n~~~\n\n"
                      "Setext\n======\n\n> ### Quoted\n\n## Last")
              (richmd-mode 1)
              (goto-char (point-min))
              (let ((text (lambda () (buffer-substring-no-properties
                                      (point) (line-end-position)))))
                (list (progn (call-interactively (key-binding (kbd "C-c C-n")))
                             (funcall text))
                      (progn (richmd-mode-next-heading 1) (funcall text))
                      (let ((current-prefix-arg 2))
                        (call-interactively (key-binding (kbd "C-c C-p")))
                        (funcall text))
                      (progn (richmd-mode-previous-heading -3) (funcall text))
                      (let ((pos (point)))
                        (condition-case nil
                            (progn (richmd-mode-next-heading 1) nil)
                          (user-error (= pos (point)))))))))
    (:equal '("New" t t t)
            (with-temp-buffer
              (insert "# Outside\n\nText\n\n## New\n\n## Outside again")
              (richmd-mode 1)
              (goto-char (point-min))
              (search-forward "Text")
              (let ((beg (line-beginning-position))
                    (end (save-excursion (forward-line 3) (point))))
                (goto-char beg)
                (insert "## Inserted\n")
                (narrow-to-region beg (+ end (length "## Inserted\n")))
                (let ((end (point-max)))
                  (richmd-mode-next-heading 1)
                  (list (buffer-substring-no-properties (point) (line-end-position))
                        (condition-case nil
                            (progn (richmd-mode-next-heading 1) nil)
                          (user-error t))
                        (and (= (point-min) beg) (= (point-max) end))
                        (null richmd-mode--refresh-timer))))))))

(cort-deftest richmd-mode-fence-indentation
  '((:equal '(richmd-mode-code-block-face richmd-mode-code-block-face
              richmd-mode-bold-face)
            (with-temp-buffer
              (insert "> - Item\n>   ~~~text\n>   **before**\n>\n"
                      ">   **after**\n>   ~~~~\n> **outside**")
              (richmd-mode 1)
              (mapcar (lambda (word) (richmd-mode-tests--property-at word 'face))
                      '("before" "after" "outside"))))
    (:equal '(richmd-mode-code-block-face richmd-mode-bold-face 8)
            (with-temp-buffer
              (setq-local tab-width 8)
              (insert "- Item\n  ```text\n\t**literal**\n\t```\n**outside**")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "literal" 'face)
                    (richmd-mode-tests--property-at "outside" 'face)
                    tab-width)))
    (:equal '(richmd-mode-code-block-face richmd-mode-bold-face)
            (with-temp-buffer
              (insert "> > - Item\n> >   ~~~text\n> >   **literal**\n> **outside**")
              (richmd-mode 1)
              (list (richmd-mode-tests--property-at "literal" 'face)
                    (richmd-mode-tests--property-at "outside" 'face))))))

(cort-deftest richmd-mode-reveal-nested-markup
  '((:equal '(("_" "_") ("**" "**") nil)
            (with-temp-buffer
              (insert "A **bold _italic_ word** outside")
              (let ((richmd-mode-reveal-markup t)
                    (markers (lambda ()
                               (save-restriction
                                 (widen)
                                 (mapcar #'richmd-mode--marker-text
                                         richmd-mode--revealed-markers)))))
                (richmd-mode 1)
                (goto-char (point-min))
                (search-forward "italic")
                (let ((inner
                       (save-restriction
                         (narrow-to-region (- (point) 3) (point))
                         (richmd-mode--reveal-at-point)
                         (funcall markers))))
                  (search-forward "word")
                  (richmd-mode--reveal-at-point)
                  (let ((outer (funcall markers)))
                    (goto-char (point-max))
                    (richmd-mode--reveal-at-point)
                    (list inner outer (funcall markers)))))))
    (:equal '(t t () ())
            (with-temp-buffer
              (insert "**bold** tail\n#")
              (let ((richmd-mode-reveal-markup t))
                (richmd-mode 1)
                (goto-char (point-min))
                (search-forward "bold")
                (richmd-mode--reveal-at-point)
                (let ((old-overlays (copy-sequence richmd-mode--overlays)))
                  (goto-char (point-min))
                  (insert "Prefix ")
                  (let ((stable-reveal
                         (progn (richmd-mode--reveal-at-point)
                                (not (null richmd-mode--revealed-markers)))))
                    (richmd-mode-fontify-buffer)
                    (let ((old-cleared (not (cl-some #'overlay-buffer old-overlays))))
                      (narrow-to-region (point) (1+ (point)))
                      (richmd-mode -1)
                      (widen)
                      (list stable-reveal old-cleared richmd-mode--revealed-markers
                            (cl-remove-if-not
                             (lambda (ov) (overlay-get ov 'richmd-mode))
                             (apply #'append (overlay-lists))))))))))))

(cort-deftest richmd-mode-checkbox-fresh-and-accessible
  '((:equal '(t t t t)
            (with-temp-buffer
              (insert "- [ ] task\n")
              (richmd-mode 1)
              (goto-char (point-min))
              (insert "~~~\n")
              (let ((protected
                     (condition-case nil
                         (progn (richmd-mode-toggle-checkbox) nil)
                       (user-error (looking-at-p "- \\[ \\]")))))
                (delete-region (point-min) (line-beginning-position))
                (let ((beg (point))
                      (end (line-end-position)))
                  (narrow-to-region (+ beg 5) end)
                  (let ((inaccessible
                         (condition-case nil
                             (progn (richmd-mode-toggle-checkbox) nil)
                           (user-error t))))
                    (widen)
                    (narrow-to-region (+ beg 2) end)
                    (richmd-mode-toggle-checkbox)
                    (list protected inaccessible
                          (save-excursion
                            (goto-char (point-min))
                            (looking-at-p "\\[x\\]"))
                          (= (point-min) (+ beg 2))))))))))

(cort-deftest richmd-mode-table-wide-rendered-width
  '((:equal '("┏━━━━━━━━━━┳━━━━━━┓"
              "┃  Label   ┃   n  ┃"
              "┣━━━━━━━━━━╋━━━━━━┫"
              "┃  東京 é  ┃  12  ┃"
              "┃  ok      ┃   3  ┃"
              "┗━━━━━━━━━━┻━━━━━━┛")
            (richmd-mode-tests--table-displays
             "| Label | n |\n| --- | ---: |\n| **東京**<br>é | 12 |\n| ok | 3 |"))))

(cort-deftest richmd-mode-rolls-back-on-activation-error
  '((:equal '("simulated fontify failure" nil nil nil t nil nil t 7 t t)
            (with-temp-buffer
              (insert "# Heading\n\n| a | b |\n| --- | --- |\n| 1 | 2 |\n\n**bold**\n")
              (setq-local buffer-invisibility-spec t)
              (setq-local line-spacing 7)
              (let ((original (buffer-string))
                    (foreign (make-overlay (point-min) (point-max)))
                    (err nil))
                (cl-letf (((symbol-function 'richmd-mode--fontify-headings)
                           (lambda (_beg _end)
                             (error "simulated fontify failure"))))
                  (condition-case e
                      (richmd-mode 1)
                    (error (setq err (error-message-string e)))))
                (let ((after-err
                       (list err
                             richmd-mode
                             richmd-mode--body-cookie
                             richmd-mode--overlays
                             (equal (overlays-in (point-min) (point-max))
                                    (list foreign))
                             (memq #'richmd-mode--schedule-refresh
                                   after-change-functions)
                             (memq #'richmd-mode--reveal-at-point
                                   post-command-hook)
                             buffer-invisibility-spec
                             line-spacing
                             (equal-including-properties original (buffer-string)))))
                  (richmd-mode 1)
                  (append after-err (list (not (null richmd-mode))))))))))

(cort-deftest richmd-mode-quote-and-alert-wrap-prefix
  '((:equal '(richmd-mode-alert-note-bar-face
              "   "
              richmd-mode-quote-bar-face
              (richmd-mode-quote-bar-face nil richmd-mode-quote-bar-face)
              richmd-mode-quote-bar-face
              t
              t
              t)
            (with-temp-buffer
              (insert "> [!NOTE]\n"
                      "> Alert body line\n\n"
                      "> Quoted body\n"
                      "> > Nested quote\n\n"
                      "> - Quoted list item\n")
              (put-text-property (point-min) (point-max) 'wrap-prefix "orig")
              (let ((original (buffer-string)))
                (richmd-mode 1)
                (let* ((alert-wp (richmd-mode-tests--property-at "Alert body" 'wrap-prefix))
                       (quote-wp (richmd-mode-tests--property-at "Quoted body" 'wrap-prefix))
                       (nested-wp (richmd-mode-tests--property-at "Nested quote" 'wrap-prefix))
                       (qlist-wp (richmd-mode-tests--property-at "Quoted list" 'wrap-prefix))
                       (copied (filter-buffer-substring (point-min) (point-max))))
                  (richmd-mode -1)
                  (list (get-text-property 0 'face alert-wp)
                        (substring-no-properties alert-wp)
                        (get-text-property 0 'face quote-wp)
                        (mapcar (lambda (pos) (get-text-property pos 'face nested-wp))
                                '(0 2 3))
                        (get-text-property 0 'face qlist-wp)
                        (> (length qlist-wp) (length quote-wp))
                        (equal-including-properties original copied)
                        (equal-including-properties original (buffer-string)))))))))

(defun richmd-mode-tests--spans (content)
  "Return the (TEXT FACE URL) of each inline element rendered in CONTENT."
  (with-temp-buffer
    (insert content)
    (richmd-mode 1)
    (let (spans)
      (dolist (ov (overlays-in (point-min) (point-max)))
        (when (or (overlay-get ov 'richmd-mode-inline-markers)
                  (overlay-get ov 'richmd-mode-url))
          (push (cons (overlay-start ov)
                      (list (buffer-substring-no-properties
                             (overlay-start ov) (overlay-end ov))
                            (overlay-get ov 'face)
                            (overlay-get ov 'richmd-mode-url)))
                spans)))
      (mapcar #'cdr (sort spans #'car-less-than-car)))))

(cort-deftest richmd-mode-deep-quotes
  '((:equal 599                  ; 200 two-column bars and 199 separators
            (with-temp-buffer
              (insert (apply #'concat (make-list 200 "> ")) "text\n")
              (richmd-mode 1)
              (length (get-char-property (point-min) 'display))))))

(cort-deftest richmd-mode-url-delimiters
  '((:equal '(("https://example.com" richmd-mode-bold-face nil)
              ("https://example.com" richmd-mode-link-face "https://example.com"))
            (sort (richmd-mode-tests--spans "**https://example.com**\n")
                  (lambda (a _) (eq (nth 1 a) 'richmd-mode-bold-face))))
    (:equal '(("https://x.com/__init__/a" richmd-mode-link-face "https://x.com/__init__/a"))
            (richmd-mode-tests--spans "https://x.com/__init__/a\n"))
    (:equal '(("https://x.com/__init__/a" richmd-mode-link-face "https://x.com/__init__/a"))
            (richmd-mode-tests--spans "<https://x.com/__init__/a>\n"))))

(cort-deftest richmd-mode-link-syntax
  '((:equal '(("a" richmd-mode-link-face "foo(bar)"))
            (richmd-mode-tests--spans "[a](foo\\(bar\\))\n"))
    (:equal '(("foo\nbar" richmd-mode-link-face "https://e.com"))
            (richmd-mode-tests--spans "[foo\nbar](https://e.com)\n"))
    (:equal '(("foo\nbar" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[foo\nbar][r]\n\n[r]: u\n"))
    (:equal '(("a [b]\nc" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[a [b]\nc](u)\n"))
    (:equal '(("a [b\nc] d" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[a [b\nc] d](u)\n"))
    (:equal '(("a\\]b\nc" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[a\\]b\nc](u)\n"))
    (:equal nil (richmd-mode-tests--spans "[a]\n[b\n\nc](u)\n"))
    (:equal '(("ok" richmd-mode-link-face "u") ("t" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[ok](u) [open ![open [t][r]\n\n[r]: u\n"))
    (:equal nil (richmd-mode-tests--spans "[foo\n\nbar](u)\n"))
    (:equal nil (richmd-mode-tests--spans "[foo\n\nbar][r]\n\n[r]: u\n"))
    (:equal '(("t" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[t][r]\n\n[r]: u 'title'\n"))
    (:equal '(("t" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[t][r]\n\n[r]:u (title)\n"))
    (:equal '(("t" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[t][my  id]\n\n[My id]: u\n"))
    (:equal '(("t" richmd-mode-link-face "u"))
            (richmd-mode-tests--spans "[t][ r]\n\n[ r]: u\n"))))

(cort-deftest richmd-mode-footnote-label-case
  '((:equal 8
            (with-temp-buffer
              (insert "a[^A]\n\n[^a]: note\n")
              (richmd-mode 1)
              (goto-char 4)
              (richmd-mode-open-at-point)
              (point)))))

(cort-deftest richmd-mode-open-encoded-file
  '((:equal '("/tmp/\u65e5\u672c.md" "file:///tmp/a%23b.md#c")
            (let (opened)
              (cl-letf (((symbol-function 'find-file)
                         (lambda (file &rest _) (push file opened)))
                        ((symbol-function 'browse-url)
                         (lambda (url &rest _) (push url opened))))
                (dolist (url '("\u65e5%E6%9C%AC.md" "a%23b.md#c"))
                  (with-temp-buffer
                    (setq default-directory "/tmp/")
                    (insert "[a](" url ")\n")
                    (richmd-mode 1)
                    (goto-char 2)
                    (richmd-mode-open-at-point))))
              (nreverse opened)))))

(cort-deftest richmd-mode-delimiter-runs
  '((:equal '(("bold *it*" richmd-mode-bold-face nil) ("it" richmd-mode-italic-face nil))
            (richmd-mode-tests--spans "**bold *it***\n"))
    (:equal '(("**both** it" richmd-mode-italic-face nil) ("both" richmd-mode-bold-face nil))
            (richmd-mode-tests--spans "***both** it*\n"))
    (:equal '(("bar" richmd-mode-italic-face nil))
            (richmd-mode-tests--spans "*foo **bar*\n"))
    (:equal '(("foo**bar" richmd-mode-italic-face nil))
            (richmd-mode-tests--spans "*foo**bar*\n"))
    (:equal '(("gone" richmd-mode-strikethrough-face nil))
            (richmd-mode-tests--spans "~gone~\n"))
    (:equal nil (richmd-mode-tests--spans "~a~~ ~/x ~/y\n"))))

(cort-deftest richmd-mode-block-boundaries
  '((:equal '(richmd-mode-heading-1-face richmd-mode-heading-rule-face)
            (richmd-mode-tests--faces-in "Title\n  ===\n"))
    (:equal '(richmd-mode-code-block-face richmd-mode-heading-1-face)
            (richmd-mode-tests--faces-in "# T\n    code\n"))
    (:equal '(richmd-mode-code-block-face richmd-mode-hr-face)
            (richmd-mode-tests--faces-in "***\n    code\n"))
    (:equal 'richmd-mode
            (with-temp-buffer
              (insert "### ###\n")
              (richmd-mode 1)
              (get-char-property 5 'invisible)))))

(provide 'richmd-mode-tests)

;;; richmd-mode-tests.el ends here
