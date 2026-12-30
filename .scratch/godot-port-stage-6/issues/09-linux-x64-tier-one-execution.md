# 09: Linux x86_64 tier-one execution and release gate

**What to build:** Execute the full tier-one gate and P0 corpus gate on Linux x86_64 with the pinned Blood `0.0.23` toolchain, fix any platform-specific failures, and record honest executed results.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08

**Priority:** P0 — rank 9

**Status:** ready-for-human

- [ ] Run `scripts/tier-one.sh` on Linux x86_64 (Blood `0.0.23`, Clang 16 or newer) on the integrated Stage 6 tip; capture exact output/counts and fix any Linux-only build, runtime, filesystem, or conformance failures without weakening gates.
- [ ] Run the P0 compatibility corpus gate on Linux x86_64 and record strict validate/run, repeated-trace determinism, and project immutability results.
- [ ] Run the pinned-oracle verification if a macOS arm64 oracle environment is available (as documented); otherwise record the oracle figures from the executed macOS arm64 run and mark Linux oracle execution unverified rather than inferred.
- [ ] Record Linux live-display/windowed smoke results only if actually executed on a Linux display-capable environment; otherwise mark Linux display smoke unverified while keeping headless tier-one results explicit.
- [ ] Update README/ticket tracker with executed Linux x86_64 results, remaining limitations, and Stage 6 release status. Do not claim Linux verification until the gate actually runs on Linux.
