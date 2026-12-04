;;; richmd-mode.el --- Rich rendering markdown buffer  -*- lexical-binding: t; -*-

;; Copyright (C) 2026  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
;; Version: 0.0.1
;; Keywords: convenience
;; Package-Requires: ((emacs "30.2"))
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

;; Rich rendering markdown buffer using overlays, styled after GitHub.

;;; Code:

(require 'cl-lib)
(require 'delsel)
(require 'face-remap)
(require 'subr-x)

(defgroup richmd nil
  "Rich rendering markdown buffer."
  :group 'convenience
  :prefix "richmd-mode-"
  :link '(url-link :tag "Github" "https://github.com/conao3/richmd-mode.el"))

(defface richmd-mode-body-face
  '((t :inherit variable-pitch))
  "Face applied to the buffer for proportional body rendering."
  :group 'richmd)

(defface richmd-mode-heading-1-face
  '((t :inherit (variable-pitch outline-1) :height 2.0 :weight bold))
  "Face for level-1 headings."
  :group 'richmd)

(defface richmd-mode-heading-2-face
  '((t :inherit (variable-pitch outline-2) :height 1.5 :weight bold))
  "Face for level-2 headings."
  :group 'richmd)

(defface richmd-mode-heading-rule-face
  '((((background light)) :overline "#d1d9e0" :height 1.6)
    (((background dark))  :overline "#3d444d" :height 1.6))
  "Face drawing the bottom rule under level-1 and level-2 headings.
GitHub separates the heading from its rule with padding; the rule
is rendered on the blank line that follows the heading (one
buffer line, so it stays aligned under
`display-line-numbers-mode') rather than as a glyph underline,
which would collide with the descenders of the large heading
font.  The `:height' multiplier inflates that blank line so the
rule sits with the same vertical breathing room GitHub gives it."
  :group 'richmd)

(defface richmd-mode-heading-3-face
  '((t :inherit (variable-pitch outline-3) :height 1.25 :weight bold))
  "Face for level-3 headings."
  :group 'richmd)

(defface richmd-mode-heading-4-face
  '((t :inherit (variable-pitch outline-4) :weight bold))
  "Face for level-4 headings."
  :group 'richmd)

(defface richmd-mode-heading-5-face
  '((t :inherit (variable-pitch outline-5) :weight bold :height 0.875))
  "Face for level-5 headings."
  :group 'richmd)

(defface richmd-mode-heading-6-face
  '((((background light)) :inherit (variable-pitch outline-6)
     :weight bold :height 0.85 :foreground "#656d76")
    (((background dark))  :inherit (variable-pitch outline-6)
     :weight bold :height 0.85 :foreground "#8b949e"))
  "Face for level-6 headings."
  :group 'richmd)

(defface richmd-mode-bold-face
  '((t :inherit bold))
  "Face for bold text."
  :group 'richmd)

(defface richmd-mode-italic-face
  '((t :inherit variable-pitch :slant italic))
  "Face for italic text.
Inherits `variable-pitch' so it matches the proportional body
font; `richmd-mode--apply-fonts' substitutes an italic-capable
family when the resolved body font has no italic variant."
  :group 'richmd)

(defface richmd-mode-strikethrough-face
  '((t :strike-through t))
  "Face for strikethrough text."
  :group 'richmd)

(defface richmd-mode-code-face
  '((((background light)) :inherit fixed-pitch
     :background "#eaeef2" :foreground "#1f2328" :height 0.85)
    (((background dark))  :inherit fixed-pitch
     :background "#343942" :foreground "#e6edf3" :height 0.85))
  "Face for inline code.

GitHub renders inline code at roughly 85% of the surrounding font
size on a tinted background with no border; the size drop also
shrinks the glyph cell vertically and prevents the grey
background from visually merging with the `line-spacing' area of
adjacent lines."
  :group 'richmd)

(defface richmd-mode-code-block-face
  '((((background light)) :inherit fixed-pitch :background "#f6f8fa" :extend t)
    (((background dark))  :inherit fixed-pitch :background "#161b22" :extend t))
  "Face for fenced code blocks."
  :group 'richmd)

(defface richmd-mode-code-block-lang-face
  '((((background light)) :inherit fixed-pitch :foreground "#59636e"
     :background "#eaeef2" :extend t :height 0.9)
    (((background dark))  :inherit fixed-pitch :foreground "#8b949e"
     :background "#21262d" :extend t :height 0.9))
  "Face for the language tag line of a fenced code block."
  :group 'richmd)

(defface richmd-mode-link-face
  '((((background light)) :inherit variable-pitch :foreground "#0969da")
    (((background dark))  :inherit variable-pitch :foreground "#2f81f7"))
  "Face for links."
  :group 'richmd)

(defface richmd-mode-quote-face
  '((((background light)) :inherit variable-pitch :foreground "#59636e" :slant italic)
    (((background dark))  :inherit variable-pitch :foreground "#8b949e" :slant italic))
  "Face for blockquote text."
  :group 'richmd)

(defface richmd-mode-footnote-face
  '((((background light)) :inherit variable-pitch :foreground "#0969da" :height 0.85)
    (((background dark))  :inherit variable-pitch :foreground "#2f81f7" :height 0.85))
  "Face for footnote references and definition markers."
  :group 'richmd)

(defface richmd-mode-alert-note-face
  '((((background light)) :foreground "#0969da" :weight bold)
    (((background dark))  :foreground "#2f81f7" :weight bold))
  "Face for the title of a GitHub `[!NOTE]' alert."
  :group 'richmd)

(defface richmd-mode-alert-tip-face
  '((((background light)) :foreground "#1a7f37" :weight bold)
    (((background dark))  :foreground "#3fb950" :weight bold))
  "Face for the title of a GitHub `[!TIP]' alert."
  :group 'richmd)

(defface richmd-mode-alert-important-face
  '((((background light)) :foreground "#8250df" :weight bold)
    (((background dark))  :foreground "#a371f7" :weight bold))
  "Face for the title of a GitHub `[!IMPORTANT]' alert."
  :group 'richmd)

(defface richmd-mode-alert-warning-face
  '((((background light)) :foreground "#9a6700" :weight bold)
    (((background dark))  :foreground "#d29922" :weight bold))
  "Face for the title of a GitHub `[!WARNING]' alert."
  :group 'richmd)

(defface richmd-mode-alert-caution-face
  '((((background light)) :foreground "#cf222e" :weight bold)
    (((background dark))  :foreground "#f85149" :weight bold))
  "Face for the title of a GitHub `[!CAUTION]' alert."
  :group 'richmd)

(defface richmd-mode-alert-note-bar-face
  '((((background light)) :background "#0969da" :foreground "#0969da")
    (((background dark))  :background "#2f81f7" :foreground "#2f81f7"))
  "Bar face for a GitHub `[!NOTE]' alert block."
  :group 'richmd)

(defface richmd-mode-alert-tip-bar-face
  '((((background light)) :background "#1a7f37" :foreground "#1a7f37")
    (((background dark))  :background "#3fb950" :foreground "#3fb950"))
  "Bar face for a GitHub `[!TIP]' alert block."
  :group 'richmd)

(defface richmd-mode-alert-important-bar-face
  '((((background light)) :background "#8250df" :foreground "#8250df")
    (((background dark))  :background "#a371f7" :foreground "#a371f7"))
  "Bar face for a GitHub `[!IMPORTANT]' alert block."
  :group 'richmd)

(defface richmd-mode-alert-warning-bar-face
  '((((background light)) :background "#9a6700" :foreground "#9a6700")
    (((background dark))  :background "#d29922" :foreground "#d29922"))
  "Bar face for a GitHub `[!WARNING]' alert block."
  :group 'richmd)

(defface richmd-mode-alert-caution-bar-face
  '((((background light)) :background "#cf222e" :foreground "#cf222e")
    (((background dark))  :background "#f85149" :foreground "#f85149"))
  "Bar face for a GitHub `[!CAUTION]' alert block."
  :group 'richmd)

(defface richmd-mode-quote-bar-face
  '((((background light)) :background "#d0d7de" :foreground "#d0d7de")
    (((background dark))  :background "#3d444d" :foreground "#3d444d"))
  "Face used to draw the left bar of blockquotes."
  :group 'richmd)

(defface richmd-mode-hr-face
  '((((background light)) :inherit fixed-pitch :foreground "#d1d9e0"
     :strike-through "#d1d9e0")
    (((background dark))  :inherit fixed-pitch :foreground "#3d444d"
     :strike-through "#3d444d"))
  "Face for horizontal rules."
  :group 'richmd)

(defface richmd-mode-table-face
  '((t :inherit fixed-pitch))
  "Face for rendered Markdown tables."
  :group 'richmd)

(defface richmd-mode-table-rule-face
  '((((background light)) :inherit fixed-pitch :foreground "#d0d7de")
    (((background dark))  :inherit fixed-pitch :foreground "#3d444d"))
  "Face for the box-drawing borders of rendered tables."
  :group 'richmd)

(defface richmd-mode-table-header-face
  '((t :inherit fixed-pitch :weight bold))
  "Face for the header row of rendered tables."
  :group 'richmd)

(defface richmd-mode-table-row-face
  '((((background light)) :inherit fixed-pitch :background "#f6f8fa")
    (((background dark))  :inherit fixed-pitch :background "#161b22"))
  "Face for the zebra-striped alternate body rows of rendered tables."
  :group 'richmd)

(defface richmd-mode-list-bullet-face
  '((((background light)) :inherit variable-pitch :foreground "#59636e")
    (((background dark))  :inherit variable-pitch :foreground "#8b949e"))
  "Face for unordered list bullets."
  :group 'richmd)

(defface richmd-mode-ordered-marker-face
  '((((background light)) :inherit variable-pitch :foreground "#59636e")
    (((background dark))  :inherit variable-pitch :foreground "#8b949e"))
  "Face for ordered list markers."
  :group 'richmd)

(defcustom richmd-mode-list-bullets '("•" "◦" "▪" "▫")
  "Strings to substitute for unordered list markers by indent depth."
  :type '(repeat string)
  :group 'richmd)

(defcustom richmd-mode-task-open "☐"
  "Display string used in place of an open task list checkbox."
  :type 'string
  :group 'richmd)

(defcustom richmd-mode-alert-titles
  '(("NOTE"      . "ⓘ Note")
    ("TIP"       . "💡 Tip")
    ("IMPORTANT" . "❗ Important")
    ("WARNING"   . "⚠ Warning")
    ("CAUTION"   . "🛑 Caution"))
  "Display titles substituted for `[!TYPE]' tags in GitHub Alerts."
  :type '(alist :key-type string :value-type string)
  :group 'richmd)

(defcustom richmd-mode-image-prefix "🖼 "
  "Glyph inserted before the alt text of an inline image.
GitHub renders the image itself, which a buffer-only renderer
cannot.  Showing a small icon before the alt text signals at a
glance that the span is an image rather than a plain link."
  :type 'string
  :group 'richmd)

(defcustom richmd-mode-task-done "☑"
  "Display string used in place of a closed task list checkbox."
  :type 'string
  :group 'richmd)

(defcustom richmd-mode-line-spacing nil
  "Extra space below source lines outside rendered tables.

An integer measures pixels and a float measures a fraction of
the frame's default line height.  Nil adds no extra space.
This option applies only on graphic displays."
  :type '(choice (const :tag "None" nil)
                 (integer :tag "Pixels")
                 (float :tag "Fraction"))
  :group 'richmd)

(defcustom richmd-mode-body-font-family
  '("-apple-system" "BlinkMacSystemFont" "Segoe UI" "Noto Sans"
    "Helvetica" "Arial" "DejaVu Sans" "Liberation Sans" "sans-serif")
  "Candidate font families for body text, tried in order.

Mirrors GitHub's `--fontStack-sansSerif' so a Markdown buffer
rendered by `richmd-mode' picks up the same proportional font
Mo (and github.com) renders with.  The first family that is
actually installed wins; the search is performed once per
`richmd-mode' activation and the result is applied as a
buffer-local remap of `variable-pitch'."
  :type '(repeat string)
  :group 'richmd)

(defcustom richmd-mode-code-font-family
  '("ui-monospace" "SFMono-Regular" "SF Mono" "Menlo" "Consolas"
    "Liberation Mono" "DejaVu Sans Mono" "monospace")
  "Candidate font families for code, tried in order.

Mirrors GitHub's `--fontStack-monospace'.  Applied as a
buffer-local remap of `fixed-pitch' so inline code and fenced
code blocks share the same monospace family as Mo's rendering."
  :type '(repeat string)
  :group 'richmd)

(defcustom richmd-mode-table-font-family
  '("DejaVu Sans Mono" "Noto Sans Mono" "JetBrains Mono"
    "FreeMono" "monospace")
  "Candidate font families for table box-drawing, tried in order.

The table grid uses heavy box-drawing characters (`┏┃━╋' etc.)
because their glyphs span the full cell height in well-formed
monospace fonts and the resulting borders read as a continuous
line.  Many monospace fonts (notably Liberation Mono) only ship
the LIGHT box-drawing block, so a dedicated family stack is
maintained for tables to keep the grid connected regardless of
what the user picks for `richmd-mode-code-font-family'."
  :type '(repeat string)
  :group 'richmd)

(defcustom richmd-mode-text-scale 1.0
  "Relative height multiplier for the whole rendered buffer.

Applied as a `:height' face remap on top of
`richmd-mode-body-face' when `richmd-mode' is enabled, so every
construct (headings, code, tables) scales proportionally.  The
default enlarges the body to roughly match the font size GitHub
renders Markdown at relative to a typical Emacs default of 13px."
  :type 'number
  :group 'richmd)

(defcustom richmd-mode-list-bullet-indent 4
  "Number of spaces injected before unordered list bullets for indentation.
GitHub indents lists by roughly 2em; four columns approximates
that.  The hanging indent of wrapped item lines tracks this
value, so deeper bullets keep their continuation aligned."
  :type 'integer
  :group 'richmd)

(defcustom richmd-mode-code-block-margin 2
  "Number of leading spaces shown before each fenced code block line."
  :type 'integer
  :group 'richmd)

(defcustom richmd-mode-table-cell-padding 2
  "Number of blank columns inserted on each side of a table cell.
GitHub renders table cells with roomy horizontal padding; two
fixed-pitch columns approximate that better than a single one."
  :type 'integer
  :group 'richmd)

(defcustom richmd-mode-table t
  "When non-nil, render GFM pipe tables with aligned box-drawing borders.

Imported from the `org-modern' Org rich-display library, whose
table beautification replaces the ASCII pipes and dashes with
box-drawing glyphs; here columns are additionally padded so they
line up under a fixed-pitch face."
  :type 'boolean
  :group 'richmd)

(defcustom richmd-mode-reveal-markup nil
  "When non-nil, reveal the hidden markup of the inline element at point.

Mirrors the behaviour of the `org-appear' Org rich-display
library: while point sits on a styled inline element its raw
Markdown markers are shown again so the element can be edited,
and they are hidden once point leaves."
  :type 'boolean
  :group 'richmd)

(defvar richmd-mode--table-cell-face nil)
(defvar-local richmd-mode--overlays nil)
(defvar-local richmd-mode--enabled-visual-line nil)
(defvar-local richmd-mode--enabled-cursor-intangible nil)
(defvar-local richmd-mode--revealed-span nil)
(defvar-local richmd-mode--revealed-markers nil)
(defvar-local richmd-mode--code-block-regions nil)
(defvar-local richmd-mode--code-span-regions nil)
(defvar-local richmd-mode--table-regions nil)
(defvar-local richmd-mode--setext-regions nil)
(defvar-local richmd-mode--link-defs nil)
(defvar-local richmd-mode--alert-regions nil)
(defvar-local richmd-mode--saved-line-spacing nil)
(defvar-local richmd-mode--had-local-line-spacing nil)
(defvar-local richmd-mode--added-invisibility nil)
(defvar-local richmd-mode--body-cookie nil)
(defvar-local richmd-mode--had-local-region-extract nil)
(defvar-local richmd-mode--enabled-delete-selection nil)
(defvar-local richmd-mode--had-local-delete-selection nil)
(defvar-local richmd-mode--selection-undo-group nil)
(defvar-local richmd-mode--font-cookies nil)
(defvar-local richmd-mode--refresh-timer nil)

(defvar richmd-mode)

(defun richmd-mode--heading-face (level)
  "Return the face symbol for heading LEVEL."
  (pcase level
    (1 'richmd-mode-heading-1-face)
    (2 'richmd-mode-heading-2-face)
    (3 'richmd-mode-heading-3-face)
    (4 'richmd-mode-heading-4-face)
    (5 'richmd-mode-heading-5-face)
    (_ 'richmd-mode-heading-6-face)))

(defun richmd-mode--bullet-for-depth (indent-cols)
  "Return the bullet glyph for INDENT-COLS columns of leading whitespace."
  (let* ((depth (/ indent-cols 2))
         (idx (min depth (1- (length richmd-mode-list-bullets)))))
    (nth idx richmd-mode-list-bullets)))

(defun richmd-mode--make-overlay (beg end &rest props)
  "Create a tracked overlay between BEG and END with PROPS."
  (let ((ov (make-overlay beg end nil t nil)))
    (overlay-put ov 'richmd-mode t)
    (overlay-put ov 'evaporate t)
    (while props
      (overlay-put ov (pop props) (pop props)))
    (push ov richmd-mode--overlays)
    ov))

(defun richmd-mode--inline-face (face)
  "Return FACE adapted to the current table cell, if any."
  (if (not richmd-mode--table-cell-face)
      face
    (let (attributes)
      (dolist (style (if (listp face) (reverse face) (list face)))
        (dolist (key '(:weight :slant :foreground :background :underline :strike-through))
          (let ((value (face-attribute style key nil t)))
            (unless (eq value 'unspecified)
              (setq attributes (plist-put attributes key value))))))
      (list attributes richmd-mode--table-cell-face))))

(defun richmd-mode--make-inline (omb ome cb ce xmb xme face &rest content-props)
  "Overlay an inline element with hidden markers and a styled body.
OMB..OME and XMB..XME delimit the leading and trailing markers,
CB..CE the visible content shown with FACE plus CONTENT-PROPS."
  (let* ((span (cons omb xme))
         (hide (if richmd-mode--table-cell-face '(display "") '(invisible richmd-mode)))
         (open (apply #'richmd-mode--make-overlay omb ome
                      'richmd-mode-marker t 'richmd-mode-span span hide))
         (close (apply #'richmd-mode--make-overlay xmb xme
                       'richmd-mode-marker t 'richmd-mode-span span hide)))
    (apply #'richmd-mode--make-overlay cb ce
           'face (richmd-mode--inline-face face)
           'richmd-mode-span span
           'richmd-mode-inline-markers (cons open close)
           content-props)))

(defun richmd-mode--clear-overlays ()
  "Delete every overlay owned by the current buffer's renderer."
  (mapc #'delete-overlay richmd-mode--overlays)
  (setq richmd-mode--overlays nil))

(defun richmd-mode--in-table-p (pos)
  "Return non-nil if POS is in a rendered table."
  (cl-some (lambda (region) (<= (car region) pos (cdr region)))
           richmd-mode--table-regions))

(defun richmd-mode--in-code-block-p (pos)
  "Return non-nil if POS lies inside a fenced code block or a table.
Inline fontifiers skip such regions, leaving their verbatim or
already-rendered content untouched."
  (cl-some (lambda (region)
             (and (>= pos (car region)) (< pos (cdr region))))
           (append richmd-mode--code-block-regions
                   richmd-mode--table-regions)))

(defun richmd-mode--scan-code-blocks (beg end)
  "Render fenced code blocks between BEG and END."
  (setq richmd-mode--code-block-regions nil)
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^ \\{0,3\\}\\(`\\{3,\\}\\|~\\{3,\\}\\)\\(.*\\)$" end t)
      (let* ((fence-beg (match-beginning 0))
             (fence (match-string-no-properties 1))
             (lang-beg (match-beginning 2))
             (info (match-string-no-properties 2))
             (tag (string-trim info)))
        (unless (and (eq (aref fence 0) ?`) (string-search "`" info))
          (forward-line 1)
          (let* ((body-beg (point))
                 (closed (re-search-forward
                          (concat "^ \\{0,3\\}" (regexp-quote fence)
                                  (regexp-quote (substring fence 0 1)) "*[ \t]*$")
                          end t))
                 (body-end (if closed (match-beginning 0) end))
                 (fence-end (if closed (point) end))
                 (margin (propertize (make-string richmd-mode-code-block-margin ?\s)
                                     'face 'richmd-mode-code-block-face)))
            (goto-char fence-end)
            (push (cons fence-beg fence-end) richmd-mode--code-block-regions)
            (if (string-empty-p tag)
                (richmd-mode--make-overlay fence-beg body-beg 'invisible 'richmd-mode)
              (richmd-mode--make-overlay fence-beg lang-beg 'invisible 'richmd-mode)
              (richmd-mode--make-overlay
               lang-beg body-beg 'face 'richmd-mode-code-block-lang-face
               'before-string (propertize margin 'face 'richmd-mode-code-block-lang-face)))
            (when (< body-beg body-end)
              (richmd-mode--make-overlay
               body-beg body-end 'face 'richmd-mode-code-block-face
               'line-prefix margin 'wrap-prefix margin
               'before-string (when (string-empty-p tag) margin)))
            (when closed
              (richmd-mode--make-overlay body-end fence-end 'invisible 'richmd-mode))))))))

(defun richmd-mode--scan-indented-code-blocks (beg end)
  "Detect 4-space indented code blocks in BEG..END.
A line starting with at least four spaces (or a tab) is treated as
a code block when it follows a blank line (or the start of the
buffer) and the most recent non-blank line is not a list item, so
list continuation lines are not misclassified."
  (save-excursion
    (goto-char beg)
    (while (< (point) end)
      (cond
       ((richmd-mode--in-code-block-p (point))
        (forward-line 1))
       ((and (bolp)
             (looking-at "^\\(?:    \\|\t\\)[^\n]")
             (or (= (point) (point-min))
                 (save-excursion
                   (forward-line -1)
                   (looking-at "^[ \t]*$")))
             (save-excursion
               (forward-line -1)
               (while (and (> (point) (point-min))
                           (looking-at "^[ \t]*$"))
                 (forward-line -1))
               (or (looking-at "^[ \t]*$")
                   (not (string-match-p
                         "\\`[ \t]*\\(?:[-*+][ \t]\\|[0-9]\\{1,9\\}[.)][ \t]\\)"
                         (buffer-substring-no-properties
                          (line-beginning-position)
                          (line-end-position)))))))
        (let ((bbeg (line-beginning-position))
              (block-end (line-beginning-position)))
          (while (and (< (point) end)
                      (or (looking-at "^\\(?:    \\|\t\\)")
                          (and (looking-at "^[ \t]*$")
                               (save-excursion
                                 (forward-line 1)
                                 (looking-at "^\\(?:    \\|\t\\)")))))
            (forward-line 1)
            (setq block-end (point)))
          (push (cons bbeg block-end) richmd-mode--code-block-regions)
          (richmd-mode--make-overlay
           bbeg block-end
           'face 'richmd-mode-code-block-face
           'line-prefix
           (propertize (make-string richmd-mode-code-block-margin ?\s)
                       'face 'richmd-mode-code-block-face)
           'wrap-prefix
           (propertize (make-string richmd-mode-code-block-margin ?\s)
                       'face 'richmd-mode-code-block-face))))
       (t (forward-line 1))))))

(defun richmd-mode--table-row (beg end)
  "Return the leading pipe, cell ranges, and all pipes at BEG..END."
  (save-excursion
    (goto-char beg)
    (skip-chars-forward " \t" end)
    (let ((start (point)) pipes cells)
      (goto-char end)
      (skip-chars-backward " \t" start)
      (setq end (point))
      (goto-char start)
      (while (search-forward "|" end t)
        (let ((pos (1- (point))))
          (unless (richmd-mode--escaped-p pos)
            (push pos pipes))))
      (setq pipes (nreverse pipes))
      (let* ((left (and (eq (car pipes) start) start))
             (cell-start (if left (1+ start) start)))
        (dolist (pipe (if left (cdr pipes) pipes))
          (push (cons cell-start pipe) cells)
          (setq cell-start (1+ pipe)))
        (when (< cell-start end)
          (push (cons cell-start end) cells))
        (list left (nreverse cells) pipes)))))

(defun richmd-mode--table-cell-text (cell)
  "Return the trimmed text of CELL, with escaped pipes unescaped."
  (string-replace "\\|" "|" (string-trim
                             (buffer-substring-no-properties (car cell) (cdr cell)))))

(defun richmd-mode--table-delimiter-p (cells)
  "Return non-nil if CELLS form a Markdown table delimiter."
  (and cells (cl-every (lambda (cell) (string-match-p "\\`:?-+:?\\'" cell)) cells)))

(defun richmd-mode--table-align (cell)
  "Return the alignment symbol encoded by delimiter CELL."
  (let ((l (string-prefix-p ":" cell))
        (r (string-suffix-p ":" cell)))
    (cond ((and l r) 'center)
          (r 'right)
          (t 'left))))

(defun richmd-mode--table-border (widths l m r)
  "Build a horizontal table border for WIDTHS using L, M, R junctions."
  (propertize
   (concat l
           (mapconcat
            (lambda (w)
              (make-string (+ w (* 2 richmd-mode-table-cell-padding)) ?━))
            widths m)
           r)
   'face 'richmd-mode-table-rule-face))

(cl-defstruct richmd-mode--cell
  beg end text-beg text-end columns pixels space)

(defun richmd-mode--table-visible-text (beg end face)
  "Return the visible characters in BEG..END measured in table FACE."
  (let (pieces)
    (while (< beg end)
      (let* ((next (next-overlay-change beg))
             (overlays (reverse (overlays-at beg t)))
             (style face)
             hidden)
        (dolist (ov overlays)
          (when (overlay-get ov 'richmd-mode)
            (when (or (overlay-get ov 'richmd-mode-marker)
                      (overlay-get ov 'richmd-mode-escaped))
              (setq hidden t))
            (when-let* ((inline-face (overlay-get ov 'face)))
              (setq style (list inline-face style)))
            (when (and (= (overlay-start ov) beg) (overlay-get ov 'before-string))
              (push (overlay-get ov 'before-string) pieces))))
        (unless hidden
          (push (propertize (buffer-substring-no-properties beg (min end next))
                            'face style)
                pieces))
        (setq beg next)))
    (apply #'concat (nreverse pieces))))

(defun richmd-mode--table-prepare-cell (cell face)
  "Fontify CELL in FACE and measure the resulting display."
  (pcase-let* ((`(,beg . ,end) cell)
               (text-beg (save-excursion
                           (goto-char beg)
                           (skip-chars-forward " \t" end)
                           (point)))
               (text-end (save-excursion
                           (goto-char end)
                           (skip-chars-backward " \t" text-beg)
                           (point)))
               (richmd-mode--table-cell-face face))
    (richmd-mode--fontify-inlines text-beg text-end)
    (save-excursion
      (goto-char text-beg)
      (while (search-forward "\\|" text-end t)
        (let ((escape (- (point) 2)))
          (unless (richmd-mode--escaped-p escape)
            (richmd-mode--make-overlay escape (1+ escape)
                                       'display "" 'richmd-mode-escaped t)))))
    (let* ((text (richmd-mode--table-visible-text text-beg text-end face))
           (space (and (display-graphic-p)
                       (or (string-match-p "[^ -~]" text)
                           (text-property-not-all 0 (length text) 'face face text))
                       (richmd-mode--string-pixel-width (propertize " " 'face face))))
           (pixels (and space (> space 0) (richmd-mode--string-pixel-width text))))
      (make-richmd-mode--cell
       :beg beg :end end :text-beg text-beg :text-end text-end
       :columns (if pixels (ceiling pixels space) (string-width text))
       :pixels pixels :space space))))

(defun richmd-mode--table-padding (width face &optional pixels)
  "Return WIDTH spaces in FACE, using PIXELS when non-nil."
  (if pixels
      (propertize " " 'face face 'display (list 'space :width (list pixels)))
    (propertize (make-string width ?\s) 'face face)))

(defun richmd-mode--table-render-cell (cell width align face)
  "Render CELL in WIDTH columns with ALIGN and FACE."
  (let* ((beg (richmd-mode--cell-beg cell))
         (end (richmd-mode--cell-end cell))
         (text-beg (richmd-mode--cell-text-beg cell))
         (text-end (richmd-mode--cell-text-end cell))
         (padding richmd-mode-table-cell-padding)
         (pixels (richmd-mode--cell-pixels cell))
         (space (richmd-mode--cell-space cell))
         (unit (if pixels space 1))
         (gap (max 0 (- (* width unit) (or pixels (richmd-mode--cell-columns cell)))))
         (left (pcase align
                 ('right gap)
                 ('center (/ gap 2))
                 (_ 0)))
         (before (+ (* padding unit) left))
         (after (+ (* padding unit) (- gap left))))
    (if (= text-beg text-end)
        (richmd-mode--make-overlay
         beg end 'display (richmd-mode--table-padding (+ width (* 2 padding)) face))
      (when (< beg text-beg)
        (richmd-mode--make-overlay beg text-beg 'display ""))
      (when (< text-end end)
        (richmd-mode--make-overlay text-end end 'display ""))
      (richmd-mode--make-overlay
       text-beg text-end 'face face
       'before-string (richmd-mode--table-padding before face (and pixels before))
       'after-string (richmd-mode--table-padding after face (and pixels after))))))

(defun richmd-mode--table-append (overlay string)
  "Append STRING to OVERLAY's existing after-string."
  (overlay-put overlay 'after-string
               (concat (overlay-get overlay 'after-string) string)))

(defun richmd-mode--table-render-row (beg end row widths aligns face top bottom)
  "Render ROW at BEG..END with WIDTHS, ALIGNS and FACE.
TOP and BOTTOM, when non-nil, contain the outer rules."
  (pcase-let* ((`(,left ,cells ,_) row)
               (pipe (propertize "┃" 'face (list 'richmd-mode-table-rule-face face)))
               (prefix (when top (concat top "\n")))
               (cursor (or left (richmd-mode--cell-beg (car cells))))
               (first nil) (last nil))
    (when (< beg cursor)
      (richmd-mode--make-overlay beg cursor 'display ""))
    (when left
      (setq first (richmd-mode--make-overlay left (1+ left) 'display pipe)
            last first
            cursor (1+ left)))
    (cl-loop for width in widths for align in aligns
             for cell = (pop cells)
             do
             (if (and cell (< (richmd-mode--cell-beg cell) (richmd-mode--cell-end cell)))
                 (progn
                   (setq last (richmd-mode--table-render-cell
                               cell width align face))
                   (unless first (setq first last)))
               (richmd-mode--table-append
                last (propertize (make-string (+ width (* 2 richmd-mode-table-cell-padding))
                                             ?\s)
                                 'face face)))
             (when cell (setq cursor (richmd-mode--cell-end cell)))
             (if (and cell (eq (char-after cursor) ?|))
                 (progn
                   (setq last (richmd-mode--make-overlay cursor (1+ cursor) 'display pipe))
                   (cl-incf cursor))
               (richmd-mode--table-append last pipe)))
    (when (< cursor end)
      (richmd-mode--make-overlay cursor end 'display ""))
    (overlay-put first 'before-string
                 (concat prefix (unless left pipe) (overlay-get first 'before-string)))
    (when bottom
      (richmd-mode--table-append last (concat "\n" bottom)))))

(defun richmd-mode--table-prepare-row (row widths face)
  "Fontify cells of ROW in FACE and update column WIDTHS."
  (setf (nth 1 row)
        (cl-loop for cell in (nth 1 row)
                 for widths-tail on widths
                 for rendered = (richmd-mode--table-prepare-cell cell face)
                 collect rendered
                 do (setcar widths-tail
                            (max (car widths-tail) (richmd-mode--cell-columns rendered))))))

(defun richmd-mode--scan-tables (beg end)
  "Render GFM pipe tables between BEG and END."
  (setq richmd-mode--table-regions nil)
  (when richmd-mode-table
    (save-excursion
      (goto-char beg)
      (while (< (point) end)
        (let* ((hbeg (point))
               (hend (line-end-position))
               (head (unless (looking-at-p "    \\|\t")
                       (richmd-mode--table-row hbeg hend))))
          (forward-line 1)
          (when (and (< (point) end) (nth 2 head)
                     (not (richmd-mode--in-code-block-p hbeg))
                     (not (looking-at-p "    \\|\t")))
            (let* ((sep (richmd-mode--table-row (point) (line-end-position)))
                   (delim (mapcar #'richmd-mode--table-cell-text (nth 1 sep)))
                   (header (mapcar #'richmd-mode--table-cell-text (nth 1 head))))
              (when (and (nth 2 sep) (= (length delim) (length header))
                         (richmd-mode--table-delimiter-p delim))
                (let* ((aligns (mapcar #'richmd-mode--table-align delim))
                       (widths (make-list (length header) 0))
                       (stripe nil)
                       (lines (list (list (point) (line-end-position) nil)
                                    (list hbeg hend head))))
                  (richmd-mode--table-prepare-row head widths 'richmd-mode-table-header-face)
                  (forward-line 1)
                  (while (and (< (point) end)
                              (not (richmd-mode--in-code-block-p (point)))
                              (not (looking-at-p "    \\|\t"))
                              (or (looking-at-p " \\{0,3\\}|")
                                  (richmd-mode--paragraph-line-p (point) (line-end-position))))
                    (let* ((lend (line-end-position))
                           (row (richmd-mode--table-row (point) lend)))
                      (richmd-mode--table-prepare-row
                       row widths (if stripe 'richmd-mode-table-row-face 'richmd-mode-table-face))
                      (setq stripe (not stripe))
                      (push (list (point) lend row) lines)
                      (forward-line 1)))
                  (push (cons hbeg (cadar lines)) richmd-mode--table-regions)
                  (cl-loop for ((lbeg lend row) . rest) on (nreverse lines)
                           for i from 0
                           for top = (when (= i 0)
                                       (richmd-mode--table-border widths "┏" "┳" "┓"))
                           for bottom = (unless rest
                                          (richmd-mode--table-border widths "┗" "┻" "┛"))
                           do
                           (when (eq (char-after lend) ?\n)
                             (richmd-mode--make-overlay
                              lend (1+ lend) 'face 'richmd-mode-table-face
                              'line-height t 'line-spacing 0))
                           (if row
                               (richmd-mode--table-render-row
                                lbeg lend row widths aligns
                                (cond ((= i 0) 'richmd-mode-table-header-face)
                                      ((cl-oddp i) 'richmd-mode-table-row-face)
                                      (t 'richmd-mode-table-face))
                                top bottom)
                             (richmd-mode--make-overlay
                              lbeg lend
                              'display (richmd-mode--table-border widths "┣" "╋" "┫")
                              'after-string (when bottom (concat "\n" bottom))))))))))))))

(defun richmd-mode--fontify-headings (beg end)
  "Fontify markdown ATX headings between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^ \\{0,3\\}\\(#\\{1,6\\}\\)\\(?:[ \t]+\\(.*\\)\\|$\\)" end t)
      (unless (richmd-mode--in-code-block-p (match-beginning 0))
        (let* ((level (- (match-end 1) (match-beginning 1)))
               (face (richmd-mode--heading-face level))
               (eol (line-end-position))
               (text-beg (or (match-beginning 2) eol))
               (close (save-excursion
                        (goto-char text-beg)
                        (when (re-search-forward "[ \t]+#+[ \t]*$" eol t)
                          (match-beginning 0)))))
          (save-excursion
            (goto-char (line-beginning-position))
            (richmd-mode--make-overlay (point) text-beg
                                       'invisible 'richmd-mode))
          (when close
            (richmd-mode--make-overlay close eol 'invisible 'richmd-mode))
          (richmd-mode--make-overlay text-beg (or close eol)
                                     'face face
                                     'line-prefix nil
                                     'wrap-prefix nil)
          (when (and (<= level 2) (< eol (point-max)))
            (richmd-mode--make-overlay
             eol (1+ eol)
             'after-string
             (propertize " "
                         'face 'richmd-mode-heading-rule-face
                         'display '(space :align-to right)))
            (let ((blank (1+ eol)))
              (when (eq (char-after blank) ?\n)
                (richmd-mode--make-overlay
                 eol (1+ blank) 'cursor-intangible t)))))))))

(defun richmd-mode--in-setext-p (pos)
  "Return non-nil if POS is inside a setext heading."
  (cl-some (lambda (region)
             (and (>= pos (car region)) (< pos (cdr region))))
           richmd-mode--setext-regions))

(defun richmd-mode--fontify-setext-headings (beg end)
  "Fontify setext-style headings between BEG and END.
A non-blank paragraph line followed by a line of `=' (level 1) or
`-' (level 2) characters is rendered with the heading face; the
underline characters are replaced by a thin rule.  Per CommonMark
this takes precedence over horizontal-rule recognition when the
underline is `---'."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^\\(=+\\|-+\\)[ \t]*$" end t)
      (let* ((ubeg (match-beginning 1))
             (uend (match-end 1))
             (under (char-after ubeg))
             (level (if (eq under ?=) 1 2)))
        (when (> ubeg (point-min))
          (save-excursion
            (goto-char (1- ubeg))
            (let ((tbeg (line-beginning-position))
                  (tend (line-end-position)))
              (when (and (richmd-mode--paragraph-line-p tbeg tend)
                         (not (richmd-mode--in-code-block-p ubeg)))
                (let ((face (richmd-mode--heading-face level)))
                  (richmd-mode--make-overlay tbeg tend
                                             'face face
                                             'line-prefix nil
                                             'wrap-prefix nil)
                  (richmd-mode--make-overlay
                   ubeg uend
                   'face 'richmd-mode-heading-rule-face
                   'display '(space :align-to right))
                  (push (cons tbeg uend)
                        richmd-mode--setext-regions))))))))))

(defconst richmd-mode--thematic-break-regexp
  "^ \\{0,3\\}\\([-*_]\\)\\(?:[ \t]*\\1\\)\\{2,\\}[ \t]*$"
  "Regexp matching a CommonMark thematic break.")

(defun richmd-mode--thematic-break-p ()
  "Return non-nil if the current line is a thematic break."
  (save-excursion
    (beginning-of-line)
    (looking-at-p richmd-mode--thematic-break-regexp)))

(defun richmd-mode--fontify-horizontal-rule (beg end)
  "Fontify Markdown horizontal rules between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward richmd-mode--thematic-break-regexp end t)
      (unless (or (richmd-mode--in-code-block-p (match-beginning 0))
                  (richmd-mode--in-setext-p (match-beginning 0)))
        (richmd-mode--make-overlay (match-beginning 0) (match-end 0)
                                   'face 'richmd-mode-hr-face
                                   'display '(space :align-to right))))))

(defun richmd-mode--in-alert-p (pos)
  "Return non-nil if POS lies on a line already styled as a GitHub alert."
  (cl-some (lambda (region)
             (and (>= pos (car region)) (<= pos (cdr region))))
           richmd-mode--alert-regions))

(defun richmd-mode--quote-bars (depth face)
  "Return DEPTH quote bars in FACE, separated by plain spaces."
  (mapconcat #'identity
             (make-list depth (propertize "  " 'face face))
             " "))

(defun richmd-mode--fontify-alerts (beg end)
  "Fontify GitHub Alerts (`> [!NOTE]' …) between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            (concat "^[ \t]*\\(>\\)[ \t]+"
                    "\\[!\\(NOTE\\|TIP\\|IMPORTANT\\|WARNING\\|CAUTION\\)\\]"
                    "[ \t]*$")
            end t)
      (unless (richmd-mode--in-code-block-p (match-beginning 0))
        (let* ((type (match-string-no-properties 2))
               (title-face (intern (format "richmd-mode-alert-%s-face"
                                           (downcase type))))
               (bar-face (intern (format "richmd-mode-alert-%s-bar-face"
                                         (downcase type))))
               (title (or (cdr (assoc type richmd-mode-alert-titles)) type)))
          (richmd-mode--make-overlay
           (match-beginning 1) (match-end 1)
           'face bar-face
           'display (richmd-mode--quote-bars 1 bar-face))
          (richmd-mode--make-overlay
           (match-end 1) (match-end 0)
           'face title-face
           'display (propertize (concat " " title) 'face title-face))
          (push (cons (line-beginning-position) (line-end-position))
                richmd-mode--alert-regions)
          (forward-line 1)
          (while (and (< (point) end)
                      (looking-at "^[ \t]*\\(>\\(?:[ \t]*>\\)*\\)[ \t]?\\([^\n]*\\)$"))
            (let ((depth (cl-count ?> (match-string-no-properties 1))))
              (richmd-mode--make-overlay
               (match-beginning 1) (match-end 1)
               'display (richmd-mode--quote-bars depth bar-face))
              (richmd-mode--make-overlay (match-beginning 2) (match-end 2)
                                         'face 'richmd-mode-quote-face)
              (push (cons (line-beginning-position) (line-end-position))
                    richmd-mode--alert-regions)
              (forward-line 1))))))))

(defun richmd-mode--fontify-quotes (beg end)
  "Fontify markdown blockquote lines between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^\\(>\\(?:[ \t]*>\\)*\\)[ \t]?\\([^\n]*\\)$" end t)
      (unless (or (richmd-mode--in-code-block-p (match-beginning 0))
                  (richmd-mode--in-alert-p (match-beginning 0)))
        (let ((depth (cl-count ?> (match-string-no-properties 1))))
          (richmd-mode--make-overlay
           (match-beginning 1) (match-end 1)
           'display (richmd-mode--quote-bars depth 'richmd-mode-quote-bar-face)
           'face (when (= depth 1) 'richmd-mode-quote-bar-face))
          (richmd-mode--make-overlay (match-beginning 2) (match-end 2)
                                     'face 'richmd-mode-quote-face))))))

(defun richmd-mode--string-pixel-width (string)
  "Measure STRING using the current buffer's face remapping."
  (if (>= emacs-major-version 31)
      (funcall (symbol-function 'string-pixel-width) string (current-buffer))
    (let ((remaps face-remapping-alist)
          (table buffer-display-table)
          (tabs tab-width))
      (with-temp-buffer
        (setq-local face-remapping-alist remaps
                    buffer-display-table table
                    display-line-numbers nil
                    tab-width tabs)
        (insert string)
        (car (buffer-text-pixel-size nil nil t))))))

(defun richmd-mode--hang-indent (prefix cols)
  "Align wrapped list text under the displayed PREFIX, or COLS on a tty."
  (richmd-mode--make-overlay
   (line-beginning-position) (line-end-position)
   'wrap-prefix
   (if (display-graphic-p)
       (propertize " " 'display
                   (list 'space :width (list (richmd-mode--string-pixel-width prefix))))
     (make-string cols ?\s))))

(defun richmd-mode--fontify-task-lists (beg end)
  "Replace markdown task list checkboxes between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            "^\\([ \t]*[-*+][ \t]+\\)\\(\\[\\([ xX]\\)\\]\\)\\([ \t]+\\)"
            end t)
      (unless (richmd-mode--in-code-block-p (match-beginning 0))
        (let* ((mark (if (string-blank-p (match-string 3))
                         richmd-mode-task-open
                       richmd-mode-task-done))
               (prefix (concat (match-string-no-properties 1) mark
                               (match-string-no-properties 4)))
               (cols (+ (- (current-column) 3) (string-width mark))))
          (richmd-mode--make-overlay (match-beginning 2) (match-end 2)
                                     'display mark)
          (richmd-mode--hang-indent prefix cols))))))

(defun richmd-mode--fontify-list-bullets (beg end)
  "Replace unordered list markers between BEG and END with a bullet."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^\\([ \t]*\\)\\([-*+]\\)\\([ \t]+\\)" end t)
      (unless (or (richmd-mode--in-code-block-p (match-beginning 0))
                  (looking-at-p "\\[[ xX]\\][ \t]")
                  (richmd-mode--thematic-break-p))
        (let* ((indent (length (match-string 1)))
               (bullet (richmd-mode--bullet-for-depth indent))
               (pad (max 0 richmd-mode-list-bullet-indent))
               (marker (propertize (concat (make-string pad ?\s) bullet)
                                   'face 'richmd-mode-list-bullet-face))
               (prefix (concat (match-string-no-properties 1) marker
                               (match-string-no-properties 3))))
          (richmd-mode--make-overlay (match-beginning 2) (match-end 2)
                                     'display marker
                                     'face 'richmd-mode-list-bullet-face)
          (richmd-mode--hang-indent prefix
                                    (+ (current-column) pad (1- (string-width bullet)))))))))

(defun richmd-mode--fontify-ordered-list (beg end)
  "Subtly accent ordered list markers between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "^\\([ \t]*\\)\\([0-9]\\{1,9\\}[.)]\\)\\([ \t]+\\)" end t)
      (unless (richmd-mode--in-code-block-p (match-beginning 0))
        (richmd-mode--make-overlay (match-beginning 2) (match-end 2)
                                   'face 'richmd-mode-ordered-marker-face)
        (richmd-mode--hang-indent
         (concat (match-string-no-properties 1)
                 (propertize (match-string-no-properties 2)
                             'face 'richmd-mode-ordered-marker-face)
                 (match-string-no-properties 3))
         (current-column))))))

(defun richmd-mode--escaped-p (pos)
  "Return non-nil if POS follows an odd run of backslashes."
  (save-excursion
    (goto-char pos)
    (cl-oddp (- (skip-chars-backward "\\\\")))))

(defun richmd-mode--inline-literal-p (pos)
  "Return non-nil if inline markup at POS would be literal."
  (or (richmd-mode--in-code-block-p pos)
      (cl-some (lambda (range) (<= (car range) pos (1- (cdr range))))
               richmd-mode--code-span-regions)
      (cl-some (lambda (ov) (overlay-get ov 'richmd-mode-marker))
               (overlays-at pos))))

(defun richmd-mode--inline-paragraph-end (end)
  "Return the end of the current inline paragraph, at most END."
  (save-excursion
    (when (and (not richmd-mode--table-cell-face)
               (richmd-mode--paragraph-line-p (line-beginning-position) (line-end-position)))
      (while (and (< (line-end-position) end)
                  (save-excursion
                    (and (= (forward-line 1) 0)
                         (richmd-mode--paragraph-line-p (point) (line-end-position)))))
        (forward-line 1)))
    (min end (line-end-position))))

(defun richmd-mode--matching-backticks (size limit)
  "Find a backtick run of SIZE before LIMIT and return its start."
  (catch 'match
    (while (re-search-forward "`+" limit t)
      (when (= size (- (match-end 0) (match-beginning 0)))
        (throw 'match (match-beginning 0))))))

(defun richmd-mode--fontify-inline-code (beg end)
  "Render inline code between BEG and END.
The opening and closing backtick sequences must have the same length."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "`+" end t)
      (let* ((open (match-beginning 0))
             (content (point))
             (size (- content open)))
        (unless (or (richmd-mode--in-code-block-p open)
                    (richmd-mode--escaped-p open))
          (let ((close (or (richmd-mode--matching-backticks
                            size (min end (line-end-position)))
                           (richmd-mode--matching-backticks
                            size (richmd-mode--inline-paragraph-end end)))))
            (if (not close)
                (goto-char content)
              (let ((finish (point))
                    (text-beg content)
                    (text-end close))
                (push (cons open finish) richmd-mode--code-span-regions)
                (when (and (memq (char-after content) '(?\s ?\n))
                           (memq (char-before close) '(?\s ?\n))
                           (save-excursion
                             (goto-char content)
                             (re-search-forward "[^ \n]" close t)))
                  (cl-incf text-beg)
                  (cl-decf text-end))
                (richmd-mode--make-inline open text-beg text-beg text-end
                                          text-end finish
                                          'richmd-mode-code-face 'priority '(nil . 10))
                (save-excursion
                  (goto-char text-beg)
                  (while (search-forward "\n" text-end t)
                    (richmd-mode--make-overlay (1- (point)) (point)
                                               'display " " 'face 'richmd-mode-code-face
                                               'priority 20)))))))))))

(defun richmd-mode--emphasis-punctuation-p (char)
  "Return non-nil if CHAR is punctuation for emphasis delimiters."
  (and char
       (or (and (< char 128)
                (not (string-match-p "[[:alnum:][:space:]]" (char-to-string char))))
           (memq (get-char-code-property char 'general-category)
                 '(Pc Pd Pe Pf Pi Po Ps Sc Sk Sm So)))))

(defun richmd-mode--emphasis-side-p (outside inside)
  "Return non-nil if INSIDE can border emphasis given OUTSIDE."
  (and inside
       (not (memq inside '(?\s ?\t ?\n ?\r)))
       (not (eq (get-char-code-property inside 'general-category) 'Zs))
       (or (not (richmd-mode--emphasis-punctuation-p inside))
           (null outside)
           (memq outside '(?\s ?\t ?\n ?\r))
           (eq (get-char-code-property outside 'general-category) 'Zs)
           (richmd-mode--emphasis-punctuation-p outside))))

(defun richmd-mode--fontify-emphasis (beg end)
  "Render paired emphasis or strikethrough delimiters in BEG..END."
  (save-excursion
    (goto-char beg)
    (let (openers last-line)
      (while (re-search-forward "\\*+\\|_+\\|~+" end t)
        (let* ((opening (match-beginning 0))
               (finish (point))
               (line (line-beginning-position))
               (marker (match-string-no-properties 0))
               (size (length marker))
               (char (aref marker 0))
               (before (char-before opening))
               (after (char-after finish))
               (left (richmd-mode--emphasis-side-p before after))
               (right (richmd-mode--emphasis-side-p after before)))
          (unless (eq line last-line)
            (unless (and openers
                         (save-excursion
                           (goto-char last-line)
                           (and (richmd-mode--paragraph-line-p last-line (line-end-position))
                                (>= (richmd-mode--inline-paragraph-end end) line))))
              (setq openers nil))
            (setq last-line line))
          (unless (or (> size 3)
                      (and (eq char ?~) (/= size 2))
                      (richmd-mode--escaped-p opening)
                      (richmd-mode--inline-literal-p opening)
                      (richmd-mode--thematic-break-p))
            (let* ((underscore (eq char ?_))
                   (can-close (and right (or (not underscore) (not left)
                                              (richmd-mode--emphasis-punctuation-p after))))
                   (match (and can-close (assoc marker openers))))
              (cond
               (match
                (let ((start (cdr match)))
                  (richmd-mode--make-inline
                   start (+ start size) (+ start size) opening opening finish
                   (cond ((eq char ?~) 'richmd-mode-strikethrough-face)
                         ((= size 1) 'richmd-mode-italic-face)
                         ((= size 2) 'richmd-mode-bold-face)
                         (t '(richmd-mode-bold-face richmd-mode-italic-face)))))
                (setq openers (cdr (memq match openers))))
               ((and left (or (not underscore) (not right)
                              (richmd-mode--emphasis-punctuation-p before)))
                (push (cons marker opening) openers))))))))))

(defun richmd-mode--fontify-escapes (beg end)
  "Hide backslashes escaping ASCII punctuation between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "\\\\[!-/:-@[-`{-~]" end t)
      (let ((backslash (match-beginning 0)))
        (unless (or (richmd-mode--inline-literal-p backslash)
                    (richmd-mode--escaped-p backslash)
                    (and richmd-mode--table-cell-face (eq (char-before) ?|)))
          (if richmd-mode--table-cell-face
              (richmd-mode--make-overlay backslash (1+ backslash)
                                         'display "" 'richmd-mode-escaped t)
            (richmd-mode--make-overlay backslash (1+ backslash) 'invisible 'richmd-mode)))))))

(defun richmd-mode--paragraph-line-p (lb le)
  "Return non-nil if the line LB..LE is plain paragraph prose.
A paragraph line is non-blank, outside code blocks and tables,
and does not start a block construct."
  (let ((s (buffer-substring-no-properties lb le)))
    (and (not (richmd-mode--in-code-block-p lb))
         (string-match-p "[^ \t]" s)
         (not (string-match-p
               (concat "\\`[ \t]*\\(?:#\\{1,6\\}[ \t]\\|>\\|[-*+][ \t]"
                       "\\|[0-9]\\{1,9\\}[.)][ \t]\\||\\|```\\|~~~"
                       "\\|\\(?:[-*_][ \t]*\\)\\{3,\\}[ \t]*\\'\\)")
               s)))))

(defun richmd-mode--reflow-prose (beg end)
  "Display soft breaks in paragraph prose between BEG and END as spaces."
  (save-excursion
    (goto-char beg)
    (let (previous-prose pipe-table)
      (while (< (point) end)
        (let* ((bol (point))
               (eol (line-end-position))
               (pipe-row (save-excursion (search-forward "|" eol t)))
               (prose (and (richmd-mode--paragraph-line-p bol eol)
                           (not (richmd-mode--in-setext-p bol))
                           (not (looking-at-p "[ \t]*\\[[^]\n]+\\]:")))))
          (setq pipe-table
                (and pipe-row
                     (or pipe-table
                         (save-excursion
                           (forward-line 1)
                           (let ((row (richmd-mode--table-row
                                       (point) (line-end-position))))
                             (and (nth 2 row)
                                  (richmd-mode--table-delimiter-p
                                   (mapcar #'richmd-mode--table-cell-text
                                           (nth 1 row)))))))))
          (setq prose (and prose (not pipe-table)))
          (when (and previous-prose prose
                     (not (get-char-property (1- bol) 'display))
                     (not (save-excursion
                            (goto-char (1- bol))
                            (or (richmd-mode--escaped-p (point))
                                (and (eq (char-before) ?\s)
                                     (eq (char-before (1- (point))) ?\s))))))
            (let ((start (save-excursion
                           (goto-char (1- bol))
                           (skip-chars-backward " \t")
                           (point)))
                  (finish (save-excursion (skip-chars-forward " \t") (point))))
              (richmd-mode--make-overlay start finish 'display " ")))
          (setq previous-prose prose)
          (forward-line 1))))))

(defun richmd-mode--style-newlines (beg end)
  "Set the face and spacing of source newlines between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (search-forward "\n" end t)
      (let* ((nl (1- (point)))
             (code (richmd-mode--in-code-block-p nl)))
        (unless (or (eq (get-char-property nl 'line-spacing) 0)
                    (and code (not richmd-mode-line-spacing)))
          (richmd-mode--make-overlay
           nl (1+ nl) 'face (unless code 'default)
           'line-spacing richmd-mode-line-spacing))))))

(defun richmd-mode--scan-link-defs (beg end)
  "Collect reference link definitions in BEG..END and hide their lines."
  (setq richmd-mode--link-defs (make-hash-table :test 'equal))
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            (concat "^[ \t]*\\[\\([^]\n]+\\)\\]:[ \t]+"
                    "\\([^ \t\n\"<>]+\\|<[^>\n]+>\\)"
                    "\\(?:[ \t]+\"[^\"\n]*\"\\)?[ \t]*$")
            end t)
      (unless (or (richmd-mode--in-code-block-p (match-beginning 0))
                  (string-prefix-p "^" (match-string-no-properties 1)))
        (let ((id (downcase (string-trim (match-string-no-properties 1))))
              (url (let ((u (match-string-no-properties 2)))
                     (if (and (string-prefix-p "<" u)
                              (string-suffix-p ">" u))
                         (substring u 1 -1)
                       u))))
          (unless (gethash id richmd-mode--link-defs)
            (puthash id url richmd-mode--link-defs))
          (richmd-mode--make-overlay
           (line-beginning-position)
           (min (1+ (line-end-position)) (point-max))
           'invisible 'richmd-mode 'richmd-mode-marker t))))))

(defun richmd-mode--fontify-reference-links (beg end)
  "Fontify reference-style links between BEG and END.
Handles full (`[text][id]') and collapsed (`[id][]') forms; the
shortcut form (`[id]') is intentionally not supported because it
would collide with task-list checkboxes and GitHub alerts."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            "\\[\\([^]\n]+?\\)\\]\\[\\([^]\n]*\\)\\]"
            end t)
      (unless (or (richmd-mode--inline-literal-p (match-beginning 0))
                  (richmd-mode--escaped-p (match-beginning 0))
                  (and (> (match-beginning 0) (point-min))
                       (eq (char-before (match-beginning 0)) ?!)))
        (let* ((text (match-string-no-properties 1))
               (id-raw (match-string-no-properties 2))
               (id (downcase (if (string-empty-p id-raw) text id-raw)))
               (url (and richmd-mode--link-defs
                         (gethash id richmd-mode--link-defs))))
          (when url
            (richmd-mode--make-inline
             (match-beginning 0) (match-beginning 1)
             (match-beginning 1) (match-end 1)
             (match-end 1) (match-end 0)
             'richmd-mode-link-face
             'help-echo url)))))))

(defun richmd-mode--fontify-footnotes (beg end)
  "Style footnote references and definitions in BEG..END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "\\[\\(\\^[^]\n]+\\)\\]" end t)
      (let* ((open (match-beginning 0))
             (close (match-end 0))
             (definition (and (eq (char-after close) ?:)
                              (= open (line-beginning-position))))
             (text-beg (+ (match-beginning 1) (if definition 1 0)))
             (text-end (match-end 1)))
        (unless (or (richmd-mode--inline-literal-p open)
                    (richmd-mode--escaped-p open))
          (richmd-mode--make-inline open text-beg text-beg text-end
                                    text-end close 'richmd-mode-footnote-face))))))

(defun richmd-mode--fontify-autolinks (beg end)
  "Fontify GFM autolinks between BEG and END.
Handles angle-bracketed URLs and emails (`<url>', `<addr@host>')
and bare http/https URLs in running text; trailing sentence
punctuation is stripped from bare URLs to mirror GFM's extended
autolink rules."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            (concat "<\\(\\(?:https?\\|ftp\\|mailto\\):[^>\n[:space:]]+"
                    "\\|[^>\n@[:space:]]+@[^>\n@[:space:]]+\\)>")
            end t)
      (unless (richmd-mode--inline-literal-p (match-beginning 0))
        (richmd-mode--make-inline
         (match-beginning 0) (match-beginning 1)
         (match-beginning 1) (match-end 1)
         (match-end 1) (match-end 0)
         'richmd-mode-link-face
         'help-echo (match-string-no-properties 1)))))
  (save-excursion
    (goto-char beg)
    (while (re-search-forward "\\bhttps?://[^]<>[:space:])]+" end t)
      (let* ((mbeg (match-beginning 0))
             (mend (match-end 0))
             (before (and (> mbeg (point-min)) (char-before mbeg)))
             (face-at (get-char-property mbeg 'face)))
        (unless (or (richmd-mode--inline-literal-p mbeg)
                    (memq before '(?\( ?\[ ?> ?< ?\" ?'))
                    (eq face-at 'richmd-mode-link-face)
                    (and (listp face-at)
                         (memq 'richmd-mode-link-face face-at)))
          (while (and (> mend mbeg)
                      (memq (char-before mend) '(?. ?, ?\; ?: ?! ?\?)))
            (setq mend (1- mend)))
          (richmd-mode--make-overlay
           mbeg mend
           'face (richmd-mode--inline-face 'richmd-mode-link-face)
           'help-echo (buffer-substring-no-properties mbeg mend)))))))

(defun richmd-mode--link-destination (end)
  "Read a link URL before END and move past its closing parenthesis.
Return nil if the URL or closing parenthesis is missing."
  (let ((limit (min end (line-end-position))) destination)
    (skip-chars-forward " \t" limit)
    (let ((start (point)))
      (if (eq (char-after) ?<)
          (when (re-search-forward "<\\([^<>\n]*\\)>" limit t)
            (setq destination (match-string-no-properties 1)))
        (let ((depth 0))
          (while (and (< (point) limit)
                      (not (memq (char-after) '(?\s ?\t)))
                      (not (and (eq (char-after) ?\)) (= depth 0))))
            (pcase (char-after)
              (?\\ (when (< (1+ (point)) limit) (forward-char 1)))
              (?\( (cl-incf depth))
              (?\) (cl-decf depth)))
            (forward-char 1))
          (when (= depth 0)
            (setq destination (buffer-substring-no-properties start (point)))))))
    (when (and destination
               (looking-at "[ \t]*\\(?:[ \t]+\"[^\"\n]*\"[ \t]*\\)?)"))
      (when (<= (match-end 0) limit)
        (goto-char (match-end 0))
        destination))))

(defun richmd-mode--fontify-links (beg end)
  "Fontify inline Markdown links and images between BEG and END."
  (save-excursion
    (goto-char beg)
    (while (re-search-forward
            "\\(!?\\)\\[\\(\\(?:\\\\.\\|[^][\\\\\n]\\|\\[[^][\n]*\\]\\)*\\)\\]("
            end t)
      (let ((open (match-beginning 0))
            (label-beg (match-beginning 2))
            (label-end (match-end 2))
            (image (not (string-empty-p (match-string-no-properties 1)))))
        (unless (or (richmd-mode--inline-literal-p open)
                    (richmd-mode--escaped-p open))
          (let* ((start (point))
                 (url (or (richmd-mode--link-destination end)
                          (progn (goto-char start) nil))))
            (when url
              (richmd-mode--make-inline
               open label-beg label-beg label-end label-end (point)
               'richmd-mode-link-face 'help-echo url
               'before-string (when image
                                (propertize richmd-mode-image-prefix
                                            'face (richmd-mode--inline-face
                                                   'richmd-mode-link-face)))))))))))

(defun richmd-mode--region-inline-elements (beg end)
  "Return live inline marker pairs overlapping BEG..END, outermost first."
  (let (pairs)
    (dolist (ov (overlays-in (max (point-min) (1- beg))
                             (min (point-max) (1+ end))))
      (when-let* ((markers (overlay-get ov 'richmd-mode-inline-markers))
                  (open (car markers))
                  (close (cdr markers))
                  ((and (overlay-start open) (overlay-start close)
                        (<= (point-min) (overlay-start open))
                        (<= (overlay-end close) (point-max)))))
        (push markers pairs)))
    (sort pairs
          (lambda (a b)
            (let ((start-a (overlay-start (car a)))
                  (start-b (overlay-start (car b))))
              (if (= start-a start-b)
                  (> (overlay-end (cdr a)) (overlay-end (cdr b)))
                (< start-a start-b)))))))

(defun richmd-mode--marker-text (overlay)
  "Return the raw Markdown text hidden by OVERLAY."
  (buffer-substring-no-properties (overlay-start overlay) (overlay-end overlay)))

(defun richmd-mode--toggle-delimiter-p (text)
  "Return non-nil if TEXT can serve as both inline delimiters."
  (member text '("*" "**" "***" "_" "__" "___" "~~")))

(defun richmd-mode--change-delimiter (overlay target)
  "Replace the source delimiter at OVERLAY with TARGET."
  (let ((start (overlay-start overlay)))
    (save-excursion
      (goto-char start)
      (delete-region start (overlay-end overlay))
      (insert target))))

(defun richmd-mode--repair-region-seam (closers openers left right)
  "Insert CLOSERS and OPENERS at the seam of LEFT and RIGHT styles.
Use alternate spelling for adjoining delimiters that would merge."
  (while (and closers openers
              (equal (car (last closers)) (car openers))
              (richmd-mode--toggle-delimiter-p (car openers)))
    (setq closers (butlast closers)
          openers (cdr openers)
          left (butlast left)
          right (cdr right)))
  (let* ((close (car (last closers)))
         (open (car openers))
         (same (and close open (eq (aref close 0) (aref open 0))))
         (intraword (and (not close) open (eq (aref open 0) ?_)
                         (char-before) (eq (char-syntax (char-before)) ?w))))
    (when (and (or same intraword) (richmd-mode--toggle-delimiter-p open)
               (memq (aref open 0) '(?* ?_)) right
               (overlay-start (cdar right)))
      (let ((replacement (make-string (length open) (if (eq (aref open 0) ?*) ?_ ?*))))
        (richmd-mode--change-delimiter (cdar right) replacement)
        (setcar openers replacement))))
  (when (and (not openers) closers (char-after) (eq (char-syntax (char-after)) ?w)
             (string-prefix-p "_" (car (last closers))) left)
    (let* ((last (last closers))
           (replacement (make-string (length (car last)) ?*)))
      (richmd-mode--change-delimiter (caar (last left)) replacement)
      (setcar last replacement)))
  (when openers
    (if closers
        (save-excursion
          (skip-chars-forward " \t")
          (insert (apply #'concat openers)))
      (skip-chars-forward " \t")
      (insert (apply #'concat openers))))
  (when closers
    (save-excursion
      (skip-chars-backward " \t")
      (insert (apply #'concat closers)))))

(defun richmd-mode--extract-region (extract method)
  "Run EXTRACT with METHOD, preserving inline syntax at selection edges."
  (when (and (eq method 'delete-only)
             (not richmd-mode--selection-undo-group)
             (use-region-p)
             (memq this-command '(self-insert-command yank yank-from-kill-ring
                                  clipboard-yank insert-char quoted-insert)))
    (setq richmd-mode--selection-undo-group (prepare-change-group)))
  (if (or (eq method 'bounds)
          richmd-mode-reveal-markup
          (bound-and-true-p rectangle-mark-mode)
          (not (use-region-p)))
      (funcall extract method)
    (let* ((beg (region-beginning))
           (end (region-end))
           (elements (richmd-mode--region-inline-elements beg end))
           (start beg)
           (finish end)
           left right)
      (if (or (not elements)
              (not (equal (funcall extract 'bounds) (list (cons beg end)))))
          (funcall extract method)
        (dolist (pair elements)
          (let ((body-beg (overlay-end (car pair)))
                (body-end (overlay-start (cdr pair))))
            (when (and (<= beg body-beg) (> end body-beg))
              (setq start (min start (overlay-start (car pair)))))
            (when (and (>= end body-end) (< beg body-end))
              (setq finish (max finish (overlay-end (cdr pair)))))))
        (dolist (pair elements)
          (let ((body-beg (overlay-end (car pair)))
                (body-end (overlay-start (cdr pair))))
            (when (and (< body-beg start) (<= start body-end) (> finish body-end))
              (push pair left))
            (when (and (< start body-beg) (<= body-beg finish) (< finish body-end))
              (push pair right))))
        (setq right (nreverse right))
        (let ((copy-start start)
              (copy-end finish)
              (prefix "")
              (suffix "")
              result)
          (unless (eq method 'delete-only)
            (dolist (pair left)
              (if (= start (overlay-start (cdr pair)))
                  (setq copy-start (max copy-start (overlay-end (cdr pair))))
                (setq prefix (concat (richmd-mode--marker-text (car pair)) prefix))))
            (dolist (pair right)
              (if (= finish (overlay-end (car pair)))
                  (setq copy-end (min copy-end (overlay-start (car pair))))
                (setq suffix (concat (richmd-mode--marker-text (cdr pair)) suffix))))
            (when (< copy-start copy-end)
              (setq result (concat prefix (filter-buffer-substring copy-start copy-end) suffix))))
          (when method
            (atomic-change-group
              (let ((closers (mapcar (lambda (pair) (richmd-mode--marker-text (cdr pair))) left))
                    (openers (mapcar (lambda (pair) (richmd-mode--marker-text (car pair))) right)))
                (goto-char start)
                (delete-region start finish)
                (richmd-mode--repair-region-seam closers openers left right))))
          result)))))

(defun richmd-mode--finish-selection-edit ()
  "Group a replacement and the deletion preceding it into one undo step."
  (when richmd-mode--selection-undo-group
    (undo-amalgamate-change-group richmd-mode--selection-undo-group)
    (setq richmd-mode--selection-undo-group nil)))

(defun richmd-mode--enter-editing ()
  "Enable rendered selection editing in the current buffer."
  (setq richmd-mode--had-local-region-extract (local-variable-p 'region-extract-function))
  (add-function :around (local 'region-extract-function) #'richmd-mode--extract-region)
  (add-hook 'post-command-hook #'richmd-mode--finish-selection-edit nil t)
  (unless delete-selection-mode
    (setq richmd-mode--had-local-delete-selection (local-variable-p 'delete-selection-mode)
          richmd-mode--enabled-delete-selection t)
    (setq-local delete-selection-mode t)
    (add-hook 'pre-command-hook #'delete-selection-pre-hook nil t)))

(defun richmd-mode--exit-editing ()
  "Restore the original selection editing behavior."
  (remove-function (local 'region-extract-function) #'richmd-mode--extract-region)
  (remove-hook 'post-command-hook #'richmd-mode--finish-selection-edit t)
  (richmd-mode--finish-selection-edit)
  (when (and (not richmd-mode--had-local-region-extract)
             (eq region-extract-function (default-value 'region-extract-function)))
    (kill-local-variable 'region-extract-function))
  (when richmd-mode--enabled-delete-selection
    (remove-hook 'pre-command-hook #'delete-selection-pre-hook t)
    (if richmd-mode--had-local-delete-selection
        (setq-local delete-selection-mode nil)
      (kill-local-variable 'delete-selection-mode))
    (setq richmd-mode--enabled-delete-selection nil)))

(defun richmd-mode--span-at-point ()
  "Return the inline element span (BEG . END) covering point, or nil."
  (let (span)
    (dolist (ov (overlays-in (max (point-min) (1- (point)))
                             (min (point-max) (1+ (point)))))
      (let ((s (overlay-get ov 'richmd-mode-span)))
        (when (and s (not (richmd-mode--in-table-p (point))) (>= (point) (car s)) (<= (point) (cdr s)))
          (setq span s))))
    span))

(defun richmd-mode--unreveal ()
  "Re-hide the markers of the currently revealed inline element."
  (dolist (ov richmd-mode--revealed-markers)
    (when (overlay-buffer ov)
      (overlay-put ov 'invisible 'richmd-mode)))
  (setq richmd-mode--revealed-markers nil
        richmd-mode--revealed-span nil))

(defun richmd-mode--reveal-at-point ()
  "Reveal markup of the inline element at point, hiding any previous one."
  (let ((span (and richmd-mode-reveal-markup (richmd-mode--span-at-point))))
    (unless (equal span richmd-mode--revealed-span)
      (richmd-mode--unreveal)
      (when span
        (dolist (ov (overlays-in (car span) (cdr span)))
          (when (and (overlay-get ov 'richmd-mode-marker)
                     (equal (overlay-get ov 'richmd-mode-span) span))
            (overlay-put ov 'invisible nil)
            (push ov richmd-mode--revealed-markers)))
        (setq richmd-mode--revealed-span span)))))

(defun richmd-mode--fontify-inlines (beg end)
  "Render inline Markdown between BEG and END."
  (richmd-mode--fontify-inline-code beg end)
  (richmd-mode--fontify-links beg end)
  (richmd-mode--fontify-reference-links beg end)
  (richmd-mode--fontify-footnotes beg end)
  (richmd-mode--fontify-autolinks beg end)
  (richmd-mode--fontify-emphasis beg end)
  (richmd-mode--fontify-escapes beg end))

(defun richmd-mode-fontify-buffer ()
  "Rebuild all `richmd-mode' overlays in the current buffer."
  (interactive)
  (when richmd-mode
    (save-restriction
      (widen)
      (richmd-mode--clear-overlays)
      (setq richmd-mode--code-span-regions nil
            richmd-mode--setext-regions nil
            richmd-mode--link-defs nil
            richmd-mode--alert-regions nil
            richmd-mode--table-regions nil)
      (richmd-mode--scan-code-blocks (point-min) (point-max))
      (richmd-mode--scan-indented-code-blocks (point-min) (point-max))
      (richmd-mode--scan-link-defs (point-min) (point-max))
      (richmd-mode--scan-tables (point-min) (point-max))
      (richmd-mode--fontify-setext-headings (point-min) (point-max))
      (richmd-mode--fontify-headings (point-min) (point-max))
      (richmd-mode--fontify-horizontal-rule (point-min) (point-max))
      (richmd-mode--fontify-alerts (point-min) (point-max))
      (richmd-mode--fontify-quotes (point-min) (point-max))
      (richmd-mode--fontify-task-lists (point-min) (point-max))
      (richmd-mode--fontify-list-bullets (point-min) (point-max))
      (richmd-mode--fontify-ordered-list (point-min) (point-max))
      (richmd-mode--fontify-inlines (point-min) (point-max))
      (richmd-mode--reflow-prose (point-min) (point-max))
      (richmd-mode--style-newlines (point-min) (point-max)))
    (setq richmd-mode--revealed-span nil
          richmd-mode--revealed-markers nil)
    (richmd-mode--reveal-at-point)))

(defun richmd-mode--schedule-refresh (_beg _end _len)
  "Schedule a deferred re-fontification of the buffer."
  (when (timerp richmd-mode--refresh-timer)
    (cancel-timer richmd-mode--refresh-timer))
  (setq richmd-mode--refresh-timer
        (run-with-idle-timer 0.1 nil
                             (let ((buf (current-buffer)))
                               (lambda ()
                                 (when (buffer-live-p buf)
                                   (with-current-buffer buf
                                     (when richmd-mode
                                       (richmd-mode-fontify-buffer)))))))))

(defun richmd-mode--first-available-font (families)
  "Return the first installed font family from FAMILIES, or nil."
  (cl-find-if (lambda (f)
                (and (stringp f)
                     (find-font (font-spec :family f))))
              families))

(defun richmd-mode--apply-fonts ()
  "Remap `variable-pitch' / `fixed-pitch' and table faces to chosen families.
Stores the resulting `face-remap-add-relative' cookies on
`richmd-mode--font-cookies' so they can be undone in
`richmd-mode--exit-display'."
  (setq richmd-mode--font-cookies nil)
  (let ((body (richmd-mode--first-available-font
               richmd-mode-body-font-family))
        (code (richmd-mode--first-available-font
               richmd-mode-code-font-family))
        (tbl  (richmd-mode--first-available-font
               richmd-mode-table-font-family)))
    (when body
      (push (face-remap-add-relative 'variable-pitch :family body)
            richmd-mode--font-cookies))
    (when code
      (push (face-remap-add-relative 'fixed-pitch :family code)
            richmd-mode--font-cookies))
    (when tbl
      (dolist (face '(richmd-mode-table-face
                      richmd-mode-table-rule-face
                      richmd-mode-table-header-face
                      richmd-mode-table-row-face))
        (push (face-remap-add-relative face :family tbl)
              richmd-mode--font-cookies)))
    (when (and body
               (not (find-font (font-spec :family body :slant 'italic))))
      (let ((alt (cl-find-if
                  (lambda (f) (find-font (font-spec :family f :slant 'italic)))
                  '("Noto Sans" "DejaVu Sans" "Liberation Sans"
                    "Bitstream Vera Sans" "FreeSans"))))
        (when alt
          (push (face-remap-add-relative 'richmd-mode-italic-face
                                         :family alt)
                richmd-mode--font-cookies))))))

(defun richmd-mode--enter-display ()
  "Apply buffer-local display settings for `richmd-mode'."
  (unless (or (eq buffer-invisibility-spec t)
              (memq 'richmd-mode buffer-invisibility-spec)
              (assq 'richmd-mode buffer-invisibility-spec))
    (add-to-invisibility-spec 'richmd-mode)
    (setq richmd-mode--added-invisibility t))
  (setq richmd-mode--had-local-line-spacing
        (local-variable-p 'line-spacing))
  (setq richmd-mode--saved-line-spacing line-spacing)
  (setq-local line-spacing 0)
  (unless (bound-and-true-p visual-line-mode)
    (visual-line-mode 1)
    (setq richmd-mode--enabled-visual-line t))
  (unless (bound-and-true-p cursor-intangible-mode)
    (cursor-intangible-mode 1)
    (setq richmd-mode--enabled-cursor-intangible t))
  (let ((win (get-buffer-window (current-buffer))))
    (when win
      (set-window-parameter
       win 'cursor-intangible--last-point (point))))
  (richmd-mode--apply-fonts)
  (setq richmd-mode--body-cookie
        (face-remap-add-relative 'default 'richmd-mode-body-face
                                 :height richmd-mode-text-scale)))

(defun richmd-mode--exit-display ()
  "Revert buffer-local display settings applied by `richmd-mode'."
  (when richmd-mode--body-cookie
    (face-remap-remove-relative richmd-mode--body-cookie)
    (setq richmd-mode--body-cookie nil))
  (dolist (cookie richmd-mode--font-cookies)
    (face-remap-remove-relative cookie))
  (setq richmd-mode--font-cookies nil)
  (if richmd-mode--had-local-line-spacing
      (setq-local line-spacing richmd-mode--saved-line-spacing)
    (kill-local-variable 'line-spacing))
  (when richmd-mode--enabled-visual-line
    (visual-line-mode -1)
    (setq richmd-mode--enabled-visual-line nil))
  (when richmd-mode--enabled-cursor-intangible
    (cursor-intangible-mode -1)
    (setq richmd-mode--enabled-cursor-intangible nil))
  (setq richmd-mode--saved-line-spacing nil
        richmd-mode--had-local-line-spacing nil)
  (when richmd-mode--added-invisibility
    (remove-from-invisibility-spec 'richmd-mode)
    (setq richmd-mode--added-invisibility nil)))

;;;###autoload
(define-minor-mode richmd-mode
  "Toggle rich rendering of Markdown buffers via overlays."
  :lighter " RichMd"
  (cond
   ((and richmd-mode (not richmd-mode--body-cookie))
    (richmd-mode--enter-display)
    (richmd-mode--enter-editing)
    (add-hook 'after-change-functions #'richmd-mode--schedule-refresh nil t)
    (add-hook 'post-command-hook #'richmd-mode--reveal-at-point nil t)
    (add-hook 'change-major-mode-hook #'richmd-mode--disable nil t)
    (richmd-mode-fontify-buffer))
   ((and (not richmd-mode) richmd-mode--body-cookie)
    (remove-hook 'change-major-mode-hook #'richmd-mode--disable t)
    (remove-hook 'post-command-hook #'richmd-mode--reveal-at-point t)
    (remove-hook 'after-change-functions #'richmd-mode--schedule-refresh t)
    (when (timerp richmd-mode--refresh-timer)
      (cancel-timer richmd-mode--refresh-timer)
      (setq richmd-mode--refresh-timer nil))
    (richmd-mode--clear-overlays)
    (setq richmd-mode--revealed-span nil
          richmd-mode--revealed-markers nil
          richmd-mode--code-block-regions nil
          richmd-mode--code-span-regions nil
          richmd-mode--table-regions nil
          richmd-mode--setext-regions nil
          richmd-mode--link-defs nil
          richmd-mode--alert-regions nil)
    (richmd-mode--exit-editing)
    (richmd-mode--exit-display))))

(defun richmd-mode--disable ()
  "Disable the renderer before changing major modes."
  (richmd-mode -1))

(provide 'richmd-mode)

;;; richmd-mode.el ends here
