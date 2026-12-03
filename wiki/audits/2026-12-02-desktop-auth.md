---
type: audit
date: 2026-12-02
status: Closed
tags: [audit, desktop, auth, oauth, security]
aliases: [Desktop Authentication Audit]
---
# Desktop authentication audit (2026-12-02)

## Scope

- [[Std Auth OAuth]] (`packages/pudu/v0.1/lib/Std/Auth/OAuth.pudu`)
- [[Std Desktop Session]] (`packages/pudu/v0.1/lib/Std/Desktop/Session.pudu`)
- The macOS store path of [[Std Desktop Vault]] (`packages/pudu/v0.1/lib/Std/Desktop/Vault.pudu`, `store`)
- The Windows cookieless request path (`packages/pudu/v0.1/cbits/pudu_webview_win_cookieless.cpp`)

## Method

Source-first review against the OAuth 2.0 and OpenID Connect checklists, the loopback listener checklist, the secrets handling checklist, the timing checklist, the resource exhaustion checklist, and the race checklist. Each finding names the lower-trust principal, the boundary it crosses, and an observed result. Observed results come from the fixture and live round-trip evidence named in the table; a finding marked "code path" has been traced in source but not exercised against a live server.

## Findings

| ID | Finding | Principal | Verdict | Severity | Fix | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| F1 | A forged loopback callback (wrong state or bare error) ended a sign-in | any web page or local process | confirmed | low | state checked first; foreign-state callbacks ignored | UsesOAuth forged-refusal check |
| F2 | An idle connection stalled the redirect loop past its deadline | browser speculative connection or local process | confirmed | medium (availability) | per-connection head deadline | Session.answered |
| F3 | Token requests followed redirects | compromised or misconfigured token endpoint | confirmed (code path) | low | followRedirects false | Session.exchange |
| F4 | Plain HTTP endpoints accepted | network attacker on a misconfigured provider | confirmed (code path) | low | checked and secureEndpoint | UsesOAuth endpoint check |
| F5 | A refresh rotation race signed out and deleted the current token | concurrent renewals in the same app | confirmed | medium | re-read kept token before signing out | Session.renewed |
| F6 | The macOS keychain store put the secret in the argument list | other processes reading process arguments | confirmed for same-user; cross-user needs validation on the target macOS version | medium | `security -i` over standard input | live round-trip of a secret with quotes, backslashes, `$(…)` and backticks |
| W1 | Windows cookieless headers could pass a padded or folded Set-Cookie | malicious server response | confirmed (code path) | medium | headers rebuilt from validated token and value pairs | pudu_webview_win_cookieless.cpp |
| W2 | Windows cookieless response buffered without bound | malicious server | confirmed (code path) | medium | 32 MiB cap, request timeouts | pudu_webview_win_cookieless.cpp |

## Hardening notes

| ID | Note | Principal | Severity |
| --- | --- | --- | --- |
| N1 | The browser launch argument exposes state and challenge to same-user processes | same-user process | none (same principal) |
| N2 | ID tokens are not verified by the module and must not be trusted until verified against the issuer's keys | callers of [[Std Auth OAuth]] | none (contract) |

## Follow-up

- F6 cross-user exposure needs a check on the target macOS version before the finding is closed for that case.
- W1 and W2 are confirmed by code path; a live Windows run against a malicious response is still to be recorded.
