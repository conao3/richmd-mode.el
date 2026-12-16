;;; redraw-bench.el --- Redraw scaling benchmark for richmd-mode -*- lexical-binding: t; -*-

;;; Commentary:
;; Measure `richmd-mode' initial activation and full redraw CPU time
;; across repeated 17-line GFM sections.

;;; Code:

(require 'cl-lib)
(require 'richmd-mode)

(defun richmd-bench-make-gfm (sections)
  "Generate a GFM document with SECTIONS repeated 17-line blocks."
  (let ((chunks nil))
    (dotimes (i sections)
      (let ((sec (1+ i)))
        (push (concat
               (format "## Section %d: Overview\n\n" sec)
               (format "Paragraph with **bold text**, *italic*, `inline_code_%d`, and a [link](https://example.com/%d) for rendering.\n\n" sec sec)
               "| Column A | Column B | Status |\n"
               "| --- | --- | --- |\n"
               (format "| item-%d | value-%d | ok |\n" sec (* sec 3))
               (format "| other-%d | value-%d | done |\n\n" sec (* sec 5))
               "```elisp\n"
               (format "(defun demo-fn-%d (x)\n" sec)
               "  (+ x 1))\n"
               "```\n\n"
               (format "- [x] Completed task %d with `code`\n" sec)
               (format "- [ ] Pending task %d with **note**\n\n" sec))
              chunks)))
    (apply #'concat (nreverse chunks))))

(defun richmd-bench-cpu-seconds (fn)
  "Return process CPU seconds spent evaluating FN."
  (let ((t0 (get-internal-run-time)))
    (funcall fn)
    (float-time (time-subtract (get-internal-run-time) t0))))

(defun richmd-bench-measure (text trials)
  "Measure initial enable and redraw CPU time on TEXT over TRIALS runs."
  (let ((first-times nil)
        (redraw-times nil)
        (ov-count 0)
        (actual-lines 0))
    (dotimes (_ trials)
      (with-temp-buffer
        (insert text)
        (setq actual-lines (count-lines (point-min) (point-max)))
        (garbage-collect)
        (push (richmd-bench-cpu-seconds (lambda () (richmd-mode 1))) first-times)
        (garbage-collect)
        (push (richmd-bench-cpu-seconds #'richmd-mode-fontify-buffer) redraw-times)
        (setq ov-count (length (overlays-in (point-min) (point-max))))))
    (setq first-times (sort first-times #'<)
          redraw-times (sort redraw-times #'<))
    (list :lines actual-lines
          :overlays ov-count
          :first (nth (/ (length first-times) 2) first-times)
          :redraw (nth (/ (length redraw-times) 2) redraw-times)
          :min (car redraw-times)
          :max (car (last redraw-times)))))

(defun richmd-bench-run ()
  "Run the multi-size redraw benchmark and print results to stdout."
  (setq gc-cons-threshold (* 256 1024 1024))
  (with-temp-buffer
    (insert (richmd-bench-make-gfm 2))
    (richmd-mode 1)
    (richmd-mode-fontify-buffer))
  (let ((rev (or (getenv "BENCH_REV") "HEAD"))
        (trials-default (string-to-number (or (getenv "BENCH_TRIALS") "5"))))
    (princ (format "=== %s (Emacs %s, CPU time) ===\n" rev emacs-version))
    (dolist (sc '(15 30 60 120 240))
      (let* ((txt (richmd-bench-make-gfm sc))
             (trials (if (and (string= rev "10e3e55") (>= sc 240)) 3 trials-default))
             (res (richmd-bench-measure txt trials)))
        (princ (format "lines=%4d ov=%5d first=%.4fs redraw=%.4fs (min=%.4fs max=%.4fs n=%d)\n"
                       (plist-get res :lines)
                       (plist-get res :overlays)
                       (plist-get res :first)
                       (plist-get res :redraw)
                       (plist-get res :min)
                       (plist-get res :max)
                       trials))))))

(provide 'redraw-bench)
;;; redraw-bench.el ends here
