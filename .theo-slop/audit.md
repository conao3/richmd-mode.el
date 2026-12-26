# Stage 1 audit

Base `e9e96b69437a4840186dfb2851ba7c8a484b90f3` in the Codex Cloud VM. Full review covers `.dir-locals.el`, `richmd-mode.el`, `richmd-mode-tests.el`, `test/sample.md`, `bench/redraw-bench.el`, `Makefile`, `Keg`, `.github/workflows/test.yml`, `.github/workflows/actions.lock`, `README.org`.

Ten fresh Emacs processes passed all 156 cases each. Median wall time was 0.311 s. Batch execution excludes graphical display behavior and other Emacs versions. Byte compilation warns that the optional Tree-sitter function at line 782 is unknown in this build.

## S1 Multiline labels lose links after an inner bracket

richmd-mode.el:2033-2041

`[a [b] c](u)` and `[a\nb](u)` produce URL `u`. Both `[a [b]\nc](u)` and `[a\]b\nc](u)` yield no span. The first-line search treats every `]` as terminal, including nested and escaped brackets. Check for a complete outer label within the paragraph.

## S2 List continuations depend on display tab width

richmd-mode.el:710-716,905-935

For `- item\n\n\t**more**\n`, `more` has the bold face at tab-width 4 and the code block face at 8. With four-column Markdown tabs the indent is four, below the six columns needed for code here. Use the same four-column stops as the fence scanner when classifying indented blocks.

## S3 Image test misses clickable images

richmd-mode-tests.el:114-122

The assertion counts link faces. It can fail on count changes, yet all 156 cases pass with both image guards on richmd-mode.el:2056 removed in a temporary copy. Check that alt text has neither a URL nor a link keymap, alongside the face count.

## S4 Task marker grammar appears twice

richmd-mode.el:672-679,1504-1507

The toggle command and list renderer separately encode bullets, ordered markers, state characters and trailing whitespace. Share the grammar while retaining the renderer's capture boundaries. Verify ordered and quoted tasks and checkboxes at end of line.

## S5 Single-use alert property accessor

richmd-mode.el:1337-1339,1420

`richmd-mode--in-alert-p` only calls `get-char-property` for `richmd-mode-alert`. Its sole caller checks the quote marker. An inline lookup there would preserve the position and truth value. Other property helpers have multiple callers or combine conditions.

## S6 Scale description conflicts with the default

richmd-mode.el:357-364,2409

The docstring says the default enlarges text. A relative height of 1.0 preserves the inherited height. Document the neutral multiplier separately from font selection.

## S7 Revision label overrides the trial count

bench/redraw-bench.el:71-76

At 240 sections `BENCH_REV=10e3e55` forces three trials even when `BENCH_TRIALS` specifies another count. The branch is reachable. Use the requested count consistently for comparable measurements.

No unconditional passes, purely repetitive comments, unreachable legacy paths or fixed sleeps found. The 0.1 s idle timer defers refresh and does not block. The Emacs 30 pixel-width fallback serves a supported version. No test deletion is indicated.

## Reproduction

Use the dependency revisions and Emacs build in `baseline.json`. Run from the repository root with the dependencies in the indicated temporary directories. The probes print spans followed by the two faces. The mutation runs only on a separate copy.

```sh
d=/tmp/rich27004; e=$d/emacs-30.2/src/emacs;
mkdir -p "$d/a" "$d/mut"
cp richmd-mode.el "$d/a/"
$e -Q --batch -f batch-byte-compile $d/a/richmd-mode.el
python3 - <<'PY'
import subprocess,time,json
cmd="$e -Q --batch -L $d/ansi -L $d/cort -L $d/a -l ./richmd-mode-tests.el -f cort-test-run".replace('$e','/tmp/rich27004/emacs-30.2/src/emacs').replace('$d','/tmp/rich27004').split()
samples=[]
for i in range(10):
 start=time.perf_counter_ns()
 p=subprocess.run(cmd,capture_output=True)
 samples.append(time.perf_counter_ns()-start)
 assert p.returncode==0 and b'156 Tests, 156 Expected,  0 Failed,  0 Errored' in p.stdout+p.stderr
print(json.dumps(samples))
PY
cat > "$d/probe.el" <<'EOF'
(require 'richmd-mode-tests)
(dolist (s '("[a [b] c](u)" "[a [b]\nc](u)" "[a\\]b\nc](u)" "[a\nb](u)" "![https://example.org](photo.png)"))
  (prin1 (richmd-mode-tests--spans s)) (terpri))
(dolist (tab '(4 8))
  (with-temp-buffer
    (setq-local tab-width tab)
    (insert "- item\n\n\t**more**\n")
    (richmd-mode 1)
    (prin1 (richmd-mode-tests--property-at "more" 'face)) (terpri)))
EOF
$e -Q --batch -L $d/ansi -L $d/cort -L $d/a -L . -l $d/probe.el
sed '2056s/(unless image url)/url/;2056s/(unless image richmd-mode--link-map)/richmd-mode--link-map/' richmd-mode.el > "$d/mut/richmd-mode.el"
$e -Q --batch -L $d/ansi -L $d/cort -L $d/mut -l ./richmd-mode-tests.el -f cort-test-run
```
