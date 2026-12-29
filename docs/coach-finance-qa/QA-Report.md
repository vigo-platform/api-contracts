# Coach Finance - acceptance evidence

Baseline: API contracts 94199fb; User source 1286dd6; frontend remote main 2fd1ea0. Exact deployed commit not established. Live gateway tested 2026-12-29 UTC, using an authorized coach session. No writes performed.

## Observed PASS
- Anonymous GET 401; authenticated report 200.
- Four payments, three athlete groups; manual net verified; UNKNOWN amounts excluded from received total; REAL and TEST zero.
- Daily, weekly (five buckets), monthly reports; tested count and amount conservation.
- Four single-item pages, four unique source/id pairs.
- Athlete aggregation and individual roster filtering: three groups, count/amount/scope checks all true.
- Six invalid query cases returned 400; invalid source response VALIDATION_FAILED, bilingual envelope, no-store, request ID.
- Six combined filters matched expected counts: manual recorded 1, reversed 0, online unknown 3, real 0, test 0, incompatible 0.

## NOT RUN
Wrong-role and cross-coach runtime authorization; manual create/replay/conflict/reverse; nonempty TEST/REAL cases; concurrency/load; browser acceptance; exact deployed SHA. Existing data may change; avoid comparing independent requests during writes.

## Package checks
YAML parsed; all new internal references resolved; existing paths and component definitions preserved. Full OpenAPI validator and PowerShell execution unavailable in authoring environment. Regression script is read-only and requires a quiet dataset and authorized coach token. It is not a substitute for write or security integration tests.

## Final verification - 2026-12-30

- OpenAPI validation: PASS
- Validator: @apidevtools/swagger-cli 4.0.4
- Four pre-existing OpenAPI schema defects corrected.
- Live read-only finance regression: 193/193 checks passed.
- Failed checks: 0.
- Git diff whitespace validation: PASS.

### Remaining verification

- Manual receipt creation and reversal.
- Cross-coach isolation and athlete-role rejection.
- Browser/UI acceptance.
- Full checkout-to-settlement integration.

No production data was modified by the regression suite.
