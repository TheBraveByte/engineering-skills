---
name: security-review
description: "Review an application change or a small system for security weaknesses: list assets and trust boundaries, build a small threat model, check authentication, authorisation, input handling, secrets, dependencies and logging, then rank findings by exploitability and impact with a fix and a test for each. Use before merging a change that touches logins, permissions, user input, files, payments, personal data, secrets or outbound requests, or for a first review of a small service."
---

# Security review

The aim is a short list of real weaknesses in this system, ordered by what an attacker could do with them, each with a fix. A long list of generic advice hides the one that matters.

Review only systems you own or are authorised to review. Confirm weaknesses by reading code and by tests in a local or test environment. Do not try them against production or against other people's data. This is defensive work: describe a weakness well enough to fix and test it, and no further.

**Not for:** a formal penetration test, a compliance audit, or an attack in progress, which needs your incident process.

## Inputs

- The change, or the code and configuration of the system, plus how it is deployed.
- Who uses it, with which roles, and what data it holds.
- The authorisation rules in words. If nobody has written them down, that is the first finding, because no one can check code against an unwritten rule.

## 1. Set the scope and depth

Spend effort where a mistake costs most. Review in depth if the change does any of the following. Otherwise, a pass through step 4 is usually enough.

- Adds an entry point: route, message consumer, upload, webhook, scheduled import.
- Changes who can do what, or how identity is established.
- Handles money, health, location, identity documents or credentials.
- Builds a query, command, file path, address or page from input.
- Sends requests to an address that somebody else can influence.
- Adds a dependency, or changes build or deployment permissions.

## 2. Assets and trust boundaries

List what is worth protecting, including things that are not data: the ability to send email in your name, to spend money, or to stop the service.

A trust boundary is any point where data or control passes between parties with different privileges. Draw one diagram, with every boundary crossing numbered:

```mermaid
flowchart LR
  P[Patient browser] -->|1 HTTPS| A[Booking API]
  S[Clinic staff browser] -->|2 HTTPS| A
  R[Payment provider] -->|3 webhook| A
  subgraph Private network
    A -->|4 SQL| D[(Appointments)]
    A -->|5 job| W[Reminder worker]
  end
  W -->|6 HTTPS| M[SMS provider]
```

Crossings that reviews often miss: a webhook, a file read later by another program, an administrator's page showing text typed by a user, a build job that runs a contributor's code, and one customer's data next to another's.

## 3. A small threat model

Answer [four questions](https://github.com/adamshostack/4QuestionFrame): what are we working on, what can go wrong, what will we do about it, and did we do a good job? For each numbered crossing, use the STRIDE prompts to find what can go wrong:

| Prompt | Ask |
|---|---|
| Spoofing | Can someone pretend to be this user, service or provider? |
| Tampering | Can they change data in transit, in storage or in a request? |
| Repudiation | Could someone deny an action because we have no record? |
| Information disclosure | Can they see something they should not, including in errors and logs? |
| Denial of service | Can one caller use up a shared resource cheaply? |
| Elevation of privilege | Can they do something that their role does not allow? |

Write each threat as a sentence that can be tested: "A signed-in patient changes the number in `/appointments/812` and reads another patient's appointment." Five to ten specific threats are enough for a small change. Drop any that you cannot connect to an asset.

## 4. Check the code

Trace each entry point from the request to its effect. [references/checklist.md](references/checklist.md) has detailed checks with [OWASP ASVS 5.0](https://asvs.owasp.org/) identifiers. The questions that find the most:

**Authorisation.** For every operation that takes an identifier, where is it checked that **this** caller may touch **this** object? A login check does not answer that. Prefer a query that can only return permitted rows over a check that someone has to remember. [Unguessable identifiers](https://cheatsheetseries.owasp.org/cheatsheets/Insecure_Direct_Object_Reference_Prevention_Cheat_Sheet.html) help but do not replace the check.

**Authentication.** Is every way in covered, including password reset, API keys, old endpoints and internal ports? Does logging out, disabling an account or changing a password end existing sessions?

**Input.** Is it validated on the server against [what is allowed](https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html)? Validation is not the main defence against injection. That comes from keeping data separate from code: parameterised queries, argument lists in place of shell strings, and encoding for the place where output appears.

**Outbound requests.** Can a user influence the address? Use an allowlist, and [do not follow redirects automatically](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html).

**Business rules.** What if a step is skipped, repeated, or done twice at once? What about a negative quantity? Scanners do not find these.

**Secrets.** Are any in code, history, images, logs or the browser bundle? Can each be replaced without an outage? A secret that has been exposed must be replaced, not only deleted.

**Dependencies.** Is the vulnerable part [actually reachable](https://cheatsheetseries.owasp.org/cheatsheets/Vulnerable_Dependency_Management_Cheat_Sheet.html) from untrusted input? Is a new package maintained, needed, and the one you meant to install? Are versions locked?

**Logging.** Could you reconstruct who did what after an incident? Do logs avoid passwords, tokens and [other sensitive values](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)? Do errors shown to users hide internals?

Automated scanners are useful for known dependency problems, committed secrets and common patterns. Treat each result as a question to check. A clean scan says nothing about authorisation or business rules.

## 5. Confirm each finding

Before reporting, look for the defence you might have missed: a gateway rule, a framework default, a database policy. Then write a test that shows the wrong behaviour in a test environment. If you cannot confirm it, say so and state what would settle it.

When one is confirmed, [search for the same mistake elsewhere](https://csrc.nist.gov/pubs/sp/800/218/final). It is rarely alone.

## 6. Rank by exploitability and impact

| Exploitability | Meaning |
|---|---|
| High | Remote, no special access or an ordinary account, repeatable |
| Medium | Needs a particular role, some interaction from a victim, or unusual timing |
| Low | Needs administrator access, or several other failures first |

| Impact | Meaning |
|---|---|
| High | Many people's sensitive data, money, or full control |
| Medium | Limited data or function, or one user at a time |
| Low | Little direct harm, but helps another attack |

| | Impact high | Impact medium | Impact low |
|---|---|---|---|
| **Exploitability high** | Critical: block release | High | Medium |
| **Exploitability medium** | High | Medium | Low |
| **Exploitability low** | Medium | Low | Note |

Adjust for context, and write the reason: a public service or a large number of records raises the rank, and a compensating control that you have checked lowers it.

For published vulnerabilities, start from the CVSS score, but remember that a [base score measures severity and should not be used alone to assess risk](https://www.first.org/cvss/v4.0/user-guide). Raise the rank if it appears in the [catalogue of known exploited vulnerabilities](https://www.cisa.gov/known-exploited-vulnerabilities-catalog), or if [EPSS](https://www.first.org/epss/) gives a high probability of exploitation. Lower it if the affected code is never reached.

## 7. Report

One entry for each finding:

> **1. Any signed-in patient can read any appointment. Critical.**
> **Where:** `GET /appointments/{id}`, `appointments/read.py`, crossing 1.
> **What happens:** the handler checks that the caller is signed in, then loads the appointment by number alone. Numbers are sequential.
> **Exploitability:** high, needs only an ordinary account. **Impact:** high, health information of every patient.
> **Evidence:** test `test_patient_cannot_read_other_appointment` fails with status 200.
> **Fix:** include the owner in the query, and return 404 when nothing matches.
> **Also check:** `PATCH` and the calendar export use the same loader.
> **Reference:** ASVS v5.0.0-8.2.2.

```python
# Before
appointment = db.one("SELECT * FROM appointment WHERE id = %s", [appointment_id])

# After: a row that is not yours does not exist
appointment = db.one(
    "SELECT id, starts_at, clinic_id FROM appointment WHERE id = %s AND patient_id = %s",
    [appointment_id, current_user.patient_id],
)
```

| Poor finding | Why it fails | Better |
|---|---|---|
| "Input should be sanitised." | No place, no consequence, no fix | "The `sort` parameter is joined into the SQL text in `list.py`. Map it to a fixed set of columns." |
| "Library X has a critical vulnerability." | Unknown whether it applies | "We use X only to write files. The flaw is in reading. Medium: upgrade in the next release." |

Begin the report with the scope, the overall judgement and the top findings. End with what you did **not** review and which assumptions you made. State good defences that must be kept, so that nobody removes them later. Share a serious finding privately with the owner before it appears in any public place.

## 8. Fix and check again

- Fix the class of mistake where you can: a scoped data loader protects better than a corrected line.
- Keep the failing test as a permanent one, and add its opposite, so that a permitted user still succeeds.
- Review the fix itself. A hurried fix often covers one path of three.
- If a risk is accepted, record who accepted it, why, and when to look again.

## Common failures

- Reviewing only the changed lines. The missing check is, by definition, not in the diff.
- Testing with one account. You need two ordinary users, one in another organisation, and one with no session.
- Trusting a request because it comes from the internal network.
- Marking everything high, so that nothing is.
