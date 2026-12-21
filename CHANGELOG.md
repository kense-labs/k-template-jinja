# Changelog

All notable changes to `k-template-jinja` follow [SemVer 2.0.0](https://semver.org/) and the K ecosystem versioning policy.

## [0.2.0] - 2026-12-22

### Added
- Support for `{% else %}`, `{# ... #}` comments, and `upper`/`lower`/`trim`/`safe` filters in `evaluate_block`.
- Added `clear_context`, `has_var`, and `validate_template`.
- In-place variable update in `set_var` when a key already exists.

### Changed
- Replaced heap output buffer with stack-allocated `u8[..255]` and direct delimiter scanning in `evaluate_block`.

## [0.1.3] - 2026-12-21

### Performance & Verification
- Extreme pure-K performance optimization pass (`inline fn` hot-path inlining, `as!` zero-overhead casts, branchless/hoisted arithmetic, and bounds-check elimination).
- Upgraded `k.kcl` build & CI profile to native LTO (`k build -O3 --lto --cpu=native --offline --locked`) and native `-O3` E2E task (`k test --build -O3 --offline --locked`).
- Verified **100.00%** real `clang --coverage` + `llvm-cov` `.k` E2E line coverage and dual-bound TLC 1.7.4 formal verification (`PASS x2`).

## [0.1.2] - 2026-12-20

### Changed
- Achieved **100.00% E2E `.k` source-line coverage** (81/81 executable lines via `clang --coverage` + `llvm-cov`).
- Added complete bilingual documentation (`README.md` in English + `README.zh-CN.md` in Simplified Chinese) under the MIT License.
- Re-verified `k task ci`, dual-bound TLC 1.7.4 formal proofs, source mutation counterexample, and consumer SemVer installation on K `>=0.8.5`.

## [0.1.1] - 2026-12-20

### Fixed
- Scoped internal module namespace to `template_jinja_core` (`internal/template_jinja_core.k`) to guarantee collision-free multi-package imports across the 2,020-library K ecosystem.
- Re-verified `k task ci`, dual-bound TLC 1.7.4, source mutation witness, and consumer SemVer `^0.1.0` resolution.

## [0.1.0] - 2026-12-20

### Added
- Pure-K implementation of `template_jinja` (表达式模板) on K `>=0.8.5`.
- Clean modular layout (`template_jinja.k` facade + `internal/` core).
- End-to-end test (`tests/e2e.k`), finite-domain oracle (`verification/model.k`), dual-bound TLC 1.7.4 verification, and mutation counterexample.
- Declarative `k.kcl` + `k.lock` package manifest with `tasks` and SemVer tag `v0.1.0`.
