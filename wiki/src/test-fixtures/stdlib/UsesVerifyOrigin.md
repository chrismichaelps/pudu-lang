---
type: module
path: "@root/test-fixtures/stdlib/UsesVerifyOrigin.pudu"
fidelity: Active
---
# UsesVerifyOrigin

## Purpose and interface
Fixture for [[Std Http Server Security]] `verifyOrigin`. `main` returns one digit per case, in order, where `1` means accepted. Expected output: `1111000000`.

| # | Case | Expected |
|---|------|----------|
| 1 | Exact origin `https://app.example.com` | 1 |
| 2 | Case-folded origin `https://APP.Example.com` | 1 |
| 3 | Referer with path and query on the host | 1 |
| 4 | Exact origin with port `http://localhost:8080` | 1 |
| 5 | Lookalike host `app.example.com.attacker.net` | 0 |
| 6 | Referer naming the host only in its query | 0 |
| 7 | Userinfo form `app.example.com@attacker.net` | 0 |
| 8 | Origin with no scheme `app.example.com` | 0 |
| 9 | Wrong port `localhost:9090` against `localhost:8080` | 0 |
| 10 | Neither origin nor referer | 0 |

## Grill Log
Resolved: cases 5 to 7 pin the exact-authority rule; case 8 pins refusal of scheme-less input; case 10 pins the default refusal.

## Referenced by
[[Std Http Server Security]]
