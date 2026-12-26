# CI execution time

One conditional saving in `.github/workflows/test.yml`. Group pull request runs by workflow and PR number and cancel superseded runs. Keep master pushes and manual runs independent. No workflow edits or action lock changes.

## Execution seconds

Four jobs each clone Keg once. Four sequential runs of `git clone --depth 1 https://github.com/conao3/keg.el.git DEST` into fresh directories on the Cloud VM took 0.580171785, 0.714051285, 0.649239660 and 0.675407340 wall seconds (Python perf_counter_ns, Keg 361ef1a182aaeb4bc92307870e31de0fa15ec9a0 for the first clone). Together they cost 2.618870070 runner-seconds.

For a superseded run cancelled before all four clones, that clone work plus three test processes at the local mean of 0.304980899 s gives a proxy of 3.533812767 runner-seconds avoided. This assumes all three versions match local Emacs 30.2. Actual savings depend on remaining steps and runner speed. Completed runs save zero. Parallel job durations are additive for compute cost only. Queue time, setup, compilation and lint are excluded.

## Other checks

Lint and tests use separate Keg targets. Each matrix leg runs only one test step because the snapshot conditions are mutually exclusive. No forced serial build, Nix, Cargo, source-built CI tool or explicit dependency cache appears. Keg uses a mutable shallow clone. Cache restore costs and invalidation need measurement before caching. Both jobs lack explicit timeouts. A timeout can bound a hang but saves zero seconds on healthy runs. Both action references are release tags matching actions.lock.
