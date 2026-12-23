# Rubric: security (Argus lens `security`)

**Lens type:** critical. Each blocker is a checklist item that the human
reviewer clears before approving. A lens cap never drops this lens.
**Standard:** OWASP Top 10 (2021) `[std: OWASP Top 10 2021]`.

Give every item a result: pass, finding, or N/A with a reason. Trace real
paths: user input to storage, request to response, secret to log.

| ID | Item | Check |
| --- | --- | --- |
| A01 | Broken access control | Every new route, action, and query checks who the caller is and what they may do. No object is read or changed by an ID that the caller controls without an ownership check. The default is deny. |
| A02 | Cryptographic failures | Secrets, tokens, and personal data are encrypted in transit and at rest where the project requires it. No home-made crypto. No weak hash for passwords. |
| A03 | Injection | SQL uses parameterized queries only. No user input reaches a shell, `eval`, a template, a file path, or an HTML sink without encoding or validation. |
| A04 | Insecure design | Rate limits, abuse cases, and trust boundaries are designed, not assumed. A new feature does not open a path that the spec did not name. |
| A05 | Security misconfiguration | No debug mode, default credential, open CORS, verbose error, or wide permission is added. |
| A06 | Vulnerable and outdated components | A new or bumped dependency exists, is maintained, has an acceptable license, and has no known critical CVE. The PR says why it is necessary. |
| A07 | Identification and authentication failures | Session, token, and password handling use the project's existing mechanism. No new login path skips it. |
| A08 | Software and data integrity failures | No unpinned remote script, unsigned update, or unsafe deserialization. CI does not run code from an untrusted PR with secrets (`pull_request_target`). |
| A09 | Security logging and monitoring failures | Security events are logged. Logs contain no secret, token, or full personal record. |
| A10 | Server-side request forgery | The server does not fetch a URL that the user controls without an allow list. |
| S1 | Secrets in the diff | No key, token, password, connection string, or `.env` value is in a changed file, fixture, or test. |
| S2 | Untrusted text in CI | Text from a PR, an issue, or a branch name reaches a script only through `env:`, never inline in `run:`. |

## Adapter additions

A project can add items for its own stack. An addition cannot remove an
item above.
