# CarGo Security Test Matrix

| Risk | Automated coverage |
|---|---|
| Unauthorized portal session | `tests/session-token.test.ts` rejects invalid signatures and secrets |
| Expired session | `tests/session-token.test.ts` |
| Wrong-role portal capability | `tests/security.test.ts` |
| Customer/admin separation | Next server layouts call `requirePortalRole`; RLS policy contract is checked in SQL |
| Cross-business vehicle/booking access | PostgreSQL `is_business_member` policies; SQL policy contract test |
| Duplicate booking | PostgreSQL exclusion constraint + advisory lock; Flutter concurrent repository test |
| Repeated payment | Unique successful-payment index + idempotency key; Flutter concurrent payment test |
| Invalid rental transition | PostgreSQL state function + Flutter repository state test |
| Malformed vehicle input | Portal validation test + database constraints |
| Unsupported/missing vehicle image | Portal validation tests + MIME/size constraints + publish trigger |
| Invalid verification | Verification enums, unique user/type constraint, cargo-only mutation path |
| Append-only audit | Privilege and immutable-trigger SQL contract assertions |

The SQL scripts require a provisioned local Supabase/PostgreSQL instance. They
are not evidence that a remote environment is connected; deployment credentials
and provider accounts are still required.
