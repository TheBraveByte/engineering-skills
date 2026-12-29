# Reviewing for operations

Question: what happens while this is being deployed, when it is rolled back, and when it fails at night?

The code can be correct and still cause an outage because of the order in which things arrive.

## How to check

Walk through four moments and write what breaks in each:

1. **During deployment.** Old and new versions run together. Migrations may run before or after the code. New configuration may not be there yet.
2. **Just after.** Flags are at their defaults, caches are cold, and new jobs start on every server at once.
3. **When a dependency fails.** It is slow, refuses connections, or returns errors for an hour.
4. **On rollback.** The previous version meets data, messages and configuration written by the new one.

If a step depends on something outside the repository, such as a secret that must be created first, it should be written in the change description.

## What to look for

- **Configuration.** A new required setting that is missing from the deployment files or the example file. A missing value that fails on first use rather than at start. A default that is only right for development.
- **Order.** Code that needs a migration, queue, topic or permission that will not exist yet. Two services that must be released together.
- **Flags.** A risky feature that is on by default. A flag checked in one place and not in another. No way to turn the feature off without a release.
- **No way back.** A change that cannot be undone by redeploying, without saying so. A small first release that is watched before going wider reduces this risk, as described in Google's chapter on [canary releases](https://sre.google/workbook/canarying-releases/).
- **Outside calls.** No timeout. Retries without a limit or a growing delay, which add load to a service already in trouble. One slow dependency occupying every worker.
- **Jobs.** Two copies running at once. No record of whether the job ran, finished or did nothing. Work that grows until it no longer fits the interval. No way to continue after a stop.
- **Shutdown.** Work in progress lost when the process is told to stop.
- **Visibility.** A new failure that nobody would notice. An error logged without the id needed to find the case, or a log line on every request of a busy path. Personal data in logs belongs under security.
- **Capacity.** New unbounded memory, disk, connections or paid calls per request. Multiply by real traffic.
- **Instructions.** A runbook, setup guide or alert that is now wrong.

## What not to report

- "Add more metrics" without the failure they would reveal.
- Log wording or level on rare paths.
- Resilience patterns for a call whose failure has no consequence.
- Dashboards, unless the project requires them with the change.

## Example

A shop moves its email sender's address into a setting:

```python
SENDER = os.environ["MAIL_SENDER"]
```

Finding (blocking): `MAIL_SENDER` is not in the production configuration (`deploy/production.yaml`), and the module is imported at start. Every web server would exit on deployment, including ones that never send email.

Correction: add the setting to each environment before the code is released, and say so in the description. Falling back to a default address would avoid the crash but could send mail from the wrong sender without anyone noticing, so failing at start is the better behaviour once the setting exists.
