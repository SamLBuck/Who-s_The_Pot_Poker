# Repository guidance

Before planning or implementing product features, read [docs/PRODUCT_DECISIONS.md](docs/PRODUCT_DECISIONS.md). It is the canonical owner-approved target direction, including gated features, deferred ideas, and open questions. Then review `README.md`, `PROJECT_SPEC.md`, `RELEASE_READINESS.md` and relevant `specs/`.

Older specifications describe the earlier LAN/in-memory/non-reconnecting milestone; do not silently treat those assumptions as the new consumer target. Reconcile changes through feature specifications and acceptance tests. Distinguish decisions from implemented functionality and never claim physical-device validation without evidence.

Do not implement unresolved proposals as settled requirements. Record new owner-confirmed decisions in `docs/PRODUCT_DECISIONS.md`. Follow the user's current implementation request and preserve unrelated code.
