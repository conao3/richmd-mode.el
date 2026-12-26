# Stage 2 independent disproof

Reviewed `53499e0f41d57d14e2e7ada868b75515e0b1d428`.

**5 survived / 1 disproved / 3 vetoed**

Counts include the seven audit findings and one proposal from each of 10wh.md and ci-wins.md. The audit alone has four survivors, one disproof and two vetoes. Disproved means the proposed redundancy fails inspection. Vetoed means the observation falls outside the acceptance criteria.

Independent batch probes used Debian GNU Emacs 30.1. Stage 1 used 30.2. The full Cort suite and graphical display were not rerun. No source, test or workflow files changed.

## S1 Multiline link labels (survived)

richmd-mode.el:2033-2056, richmd-mode-tests.el:1149-1157, README.org:40-43

The URL at position 2 was `u` for `[a [b] c](u)`, `[a\]b c](u)` and `[a\nb](u)`. Replacing the space before c with a newline in either single-line control lost the URL. The first-line search for any closing bracket suppresses the paragraph fallback even for escaped or nested brackets. Preserve the blank-line boundary verified by `[a\n\nb](u)` and the separate reference pass.

## S2 Tab stops in list continuations (survived)

richmd-mode.el:710-716,905-950,2300-2301, richmd-mode-tests.el:672-675,939-955

After `- item\n\n`, a tab before `**more**` produced bold at tab-width 4 and code at 8. Four spaces stayed bold and six stayed code at both widths. The two-column list prefix raises the code threshold to six. The fence scan's binding expires before the indented scan. Use local four-column stops for that entire scan, including continuation checks and marker columns. Preserve the user's tab-width.

## S3 Image test coverage (vetoed)

richmd-mode-tests.el:114-122,732-755, richmd-mode.el:468,2053-2061

The face count cannot distinguish `![alt](x)` from `[alt](x)`. Both gave one link face. Only the link had a URL and keymap. URL-shaped image alt text also had neither. The image guards work and the count still tests styling. The mutation exposes a coverage gap alone, outside the survival criteria. Keep the existing assertion.

## S4 Equivalent task matchers (disproved)

richmd-mode.el:672-700,1504-1540, richmd-mode-tests.el:779-806,1011-1034

The syntax overlaps, but the consumers require different matches. Toggle anchors a whole line with quotes and requires state in group 1. Rendering starts after indentation, accepts ordinary items and uses five groups for layout and interaction. Both recognized `> > 1) [X]`, `- [ ]` and `+ [x] t`, and rejected `1. [x]bad` as a task. No divergence justifies extracting shared fragments.

## S5 Alert property predicate (vetoed)

richmd-mode.el:1337-1339,1420,2308-2309, richmd-mode-tests.el:81-92,1081-1106

The private predicate has one live caller. It checks the marker position after alerts are styled so ordinary quote rendering skips those lines. Inlining preserves the same lookup and removes a named condition. No dead path, defect or measured gain warrants the change.

## S6 Incorrect scale documentation (survived)

richmd-mode.el:42-45,357-364,2354-2357,2408-2409, README.org:122-123

Emacs returned 130 for `(merge-face-attribute :height 1.0 130)`. The body inherits variable-pitch and font selection can affect appearance, but the default multiplier preserves height. Correct only the claim of default enlargement. Keep the customization name, type and value.

## S7 Benchmark ignores requested sample size (survived)

bench/redraw-bench.el:39-48,70-84, Makefile bench target

Running richmd-bench-run with BENCH_REV=10e3e55 and BENCH_TRIALS=1 printed trial counts 1, 1, 1, 1, 3. The revision exists and the output reports the actual count, but the historical exception overrides even a smaller explicit request at 240 sections. Honor the configured count across sizes while preserving the label, output and default of five.

## 10WH Unfinished label redraw (survived)

10wh.md, richmd-mode.el:1568-1578,1637-1669,2033-2062,2281-2282

Both inline regexes require literal `](` within the scan bound. Once past the final such pair, link and image attempts cannot succeed. Code, HTML and the separate reference pass must still run. The recursive label scan disables links. Independent full redraw measurements cleared 1.5x on the specified stress case. A later destination can defeat this shortcut, so no general speedup is claimed.

## CI Superseded PR runs (vetoed)

ci-wins.md, .github/workflows/test.yml, Makefile

One lint job and three matrix jobs clone Keg. The two test steps have mutually exclusive conditions. Cancellation needs overlapping runs with work left. The proxy sums hypothetical avoided compute across jobs and establishes no deterministic speedup. Keep run semantics and action locks unchanged. No measured cache or timeout benefit.

## Independent redraw measurements

For 10WH, byte-compile mode functions in memory and enable the mode on `[ok](u)\n` followed by 500 copies of `[unfinished label\n`. Compare the original scan A with B using a temporary runtime guard around richmd-mode--render-link. B searches backward once per links-enabled scan for the last `](` and delegates only before it. Time richmd-mode-fontify-buffer with process CPU time after collecting garbage, with a 256 MiB GC threshold. Exclude one warm-up pair and alternate BA and AB. All redraws retained source text, URL u at position 2 and 1004 overlays. The geometric mean was 16.93x and the minimum was 15.45x. These checks do not establish full overlay equivalence.

| Order | A CPU us | B CPU us | A/B |
| --- | ---: | ---: | ---: |
| BA | 193922 | 10938 | 17.73 |
| AB | 191480 | 12248 | 15.63 |
| BA | 185580 | 10532 | 17.62 |
| AB | 188762 | 10469 | 18.03 |
| BA | 191241 | 12382 | 15.45 |
| AB | 188404 | 11475 | 16.42 |
| BA | 184334 | 10346 | 17.82 |

## Safeguards

Preserve all 67 entries in api-surface.before.txt, including command signatures, bindings, faces, options, hook and feature. No removal or caller migration is required. No child victim sleeps were found. The 0.1 second idle timer at richmd-mode.el:2326 defers refresh and must remain unchanged.

WORKFLOW_ACTIONS_LOCK_NEEDED: no
