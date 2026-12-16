# Project continuity and cross-platform feature reference

This repository contains Kamal’s Mac App, Code by Kulmedia, MIT licensed.

Before an Apple silicon or Windows port, or a requested feature comparison, read:

- `docs/CROSS_PLATFORM_FEATURE_BASELINE.md` — frozen Intel v0.5 requirements and limits.
- `docs/Feature-baseline-v0.5.json` — stable feature IDs, source pointers, acceptance checks and porting notes.
- `docs/Platform-coverage.csv` — separate editable Apple silicon and Windows 11 evidence fields.
- The applicable platform handover and release/privacy documentation.

Preserve the baseline IDs and Intel implementation. Native equivalents are allowed where their semantics and gaps are documented. Keep planned/unavailable baseline items separate from existing features. Code presence, a compilation, an automated test and a physical hardware check are different kinds of evidence.

When Kamal asks to check or compare builds, consult the current source/build and available machine evidence. Report coverage, gaps, partial/unsupported items and remaining tests by feature ID. Record source commit, hardware/OS, date and evidence. Do not invent access to another machine or mark unobserved results Verified. Keep each platform’s evidence separate and preserve concurrent edits. Do not run recurring checks merely because the reference exists.

Keep monitoring read-only with respect to system settings, preserve per-category read-only MCP and sharing off at launch, and keep any eligible cache-to-Trash/Recycle Bin action behind its exact preview and separate confirmation. Do not run live stress/speed tests or real cache maintenance as part of a documentation or comparison task without the relevant user request.

Keep the published Intel release and its update feed working. Use separate platform branches/directories and installer/update routes. No privileged helper/driver or automatic repair by default. Preserve the native graphite/purple/cyan design and bounded shared collector.

Current media decision: the desktop explainer uses music and on-screen explanations. The user cancelled the proposed voiceover. Do not resume narration work unless requested again.

For documentation-only edits, validate reference consistency and links; a full application build is not needed unless code, packaging or build behaviour changed. For implementation changes, run relevant meaningful tests and retain Intel build checks.
