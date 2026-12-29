# Coach Finance API - Regression Guide

## OpenAPI validation

From the repository root:

```powershell
npx --yes @apidevtools/swagger-cli@4.0.4 validate rest/user.yaml
```

## Read-only regression

Use an authorized coach account and a quiet test dataset.

```powershell
.\tests\coach-finance\Finance-Regression.ps1 `
  -BaseUrl 'https://api.vigoapp.ir' `
  -From '2026-12-01T00:00:00Z' `
  -To '2026-12-31T00:00:00Z' `
  -AccessToken (Read-Host 'Coach access token' -AsSecureString)
```

The suite performs GET requests only.
Check counts may vary with athlete pagination.
Never commit access tokens or account credentials.

See QA-Report.md and Known-Issues.md for evidence
and remaining verification requirements.
