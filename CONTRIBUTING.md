# Contributing

Intel validation comes first. Build with `./build.sh`, run `./test.sh`, and describe the actual hardware/OS used. Do not include personal process lists or raw diagnostics in commits. Missing sensor access is a supported state; never substitute mock data in live mode.

Preserve read-only operation, bounded sampling/history and native accessibility. New collectors must report units, source, unavailable/error states and resource impact. Do not add daemons, privileged helpers, telemetry or maintenance writes without a separate design review. Apple silicon requires a separate provider with explicit coverage, not guessed Intel keys.

Original contributions use the MIT License. Document provenance and retain notices for any permitted third-party code. Proprietary tools may inform feature research but their code/assets must not be copied.
