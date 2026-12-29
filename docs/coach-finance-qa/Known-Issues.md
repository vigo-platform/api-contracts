# Known limitations and review findings

- Source-level potential mismatch: create replay after reversal returns current REVERSED receipt in backend; frontend create validator accepts only RECORDED. Not reproduced live. Coordinate fix with frontend owner.
- Settlement callback delivery gap: a settled Order not delivered to User cannot appear in finance report until callback retry/reconciliation. Real payment readiness not established.
- Team-reported UI bug unspecified; not identified by read-only API tests.
- Contract version 1.11.0 proposed; confirm release convention. Pagination defaults intentionally omitted pending exact controller confirmation. Existing Bruno requests remain in User repository; no changes made there.
