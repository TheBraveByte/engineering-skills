# Reviewing for security

Question: can someone now read, change or trigger something they should not?

Work from the people who can reach the code, not from a list of attack names. The useful unit is a path: who sends the value, what it passes through, and what it reaches.

## How to check

1. For each new or changed entry point, write down who can call it: anyone, a signed-in user, a member of one organisation, staff, another service. Include queues, scheduled jobs, file imports and webhooks.
2. Follow each value the caller controls to every query, file path, command, URL, template and log line it reaches.
3. At each read or write, ask what limits it to records this caller may touch. Being signed in is not a limit.
4. Compare with an existing entry point that does the same kind of thing correctly.
5. Look at removed lines. A deleted check or a loosened rule is easy to miss.

## What to look for

- **Access to records.** An id from the request used without checking that the caller may use that record ([CWE-639](https://cwe.mitre.org/data/definitions/639.html)). Check export, bulk, nested and background variants, not only the obvious read. Long random ids make guessing harder, but [the check is still needed](https://cheatsheetseries.owasp.org/cheatsheets/Insecure_Direct_Object_Reference_Prevention_Cheat_Sheet.html).
- **Access to actions and fields.** A new route with no permission check ([CWE-862](https://cwe.mitre.org/data/definitions/862.html)). A role, price or owner field that the request body can set. A rule enforced only in the browser. [ASVS 5.0 chapter 8](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x17-V8-Authorization.md) separates function, record and field access, which is a useful order to check them in.
- **Injection.** Queries, shell commands, paths or markup built by joining strings ([CWE-89](https://cwe.mitre.org/data/definitions/89.html)). Placeholders do not cover table names, column names or sort order. Those need a fixed list of allowed values.
- **Requests made by the server.** A URL or host taken from input ([CWE-918](https://cwe.mitre.org/data/definitions/918.html)), including one reached through a redirect.
- **Webhooks and callbacks.** A signature that is not verified, is verified after the work is done, or is computed over a parsed body in place of the original bytes. No limit on the age of a replayed message.
- **Secrets and personal data.** Values written to logs ([CWE-532](https://cwe.mitre.org/data/definitions/532.html)), error messages ([CWE-209](https://cwe.mitre.org/data/definitions/209.html)), URLs, analytics, test fixtures or a response wider than the screen needs. A secret committed to history must be replaced, not only deleted.
- **Failing open.** An exception or a timeout in a check that lets the request continue.
- **Randomness and comparison.** Reset codes or session values from a [general-purpose random generator](https://cwe.mitre.org/data/definitions/338.html). Secrets compared in a way that [leaks timing](https://cwe.mitre.org/data/definitions/208.html).
- **Abuse.** Sign-in, one-time codes, invitations and expensive queries with no limit on attempts or size ([CWE-770](https://cwe.mitre.org/data/definitions/770.html)).
- **Dependencies.** A new package: is it the intended one, is it maintained, does it run code at install time? Check that the lock file changed only as the manifest explains.

## Judging impact

Rank by what the attacker needs and what they gain. State both. "Any signed-in member can read every member's address" is blocking. "An administrator with database access could change a report title" is not a finding.

A known vulnerability in a dependency matters when this code can reach the affected function. Say whether you checked.

## What not to report

- General hardening when the main control works.
- Attacks that begin with full control of the server or the database.
- A missing rate limit on an endpoint already limited by a shared layer. Find that layer first.
- Unvalidated input that never leaves a trusted, internal source. Confirm the source.

## Example

```python
@app.get("/invoices")
@login_required
def list_invoices():
    sort = request.args.get("sort", "issued_on")
    return db.fetch(
        f"SELECT id, total FROM invoices WHERE account_id = %s ORDER BY {sort}",
        [current_account.id],
    )
```

Finding: `sort` goes into the SQL text unchanged. A signed-in customer can put an expression there and learn values from other tables by watching how the order changes. A placeholder will not fix it, because a column name cannot be a parameter. Map the allowed names (`issued_on`, `total`) to column names and reject the rest.

Not a finding: the same query limits rows to `current_account.id`, which comes from the session and not from the request.
