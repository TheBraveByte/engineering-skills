# Reviewing against requirements

Question: does the change do what was asked, all of it, and nothing surprising?

Well-written code can still solve the wrong problem. This pass compares behaviour with intent.

## How to check

1. Collect the sources: the ticket and its acceptance criteria, any specification, decisions in the discussion, and the change description. If they disagree, ask which one holds. Do not choose silently.
2. Turn them into a list of statements that can be true or false.
3. For each statement, find the code that makes it true and the test that shows it.
4. Read the diff the other way round. For each behaviour that changed, find the statement that asked for it.

Mark each statement as met, partly met, missing or not verifiable, with a location. When there is no ticket, review against the description and say that you did.

## What to look for

- A criterion met only on the main path: it works for a new record but not an edited one, on the web but not in the import job.
- A criterion the description calls done, with no code behind it.
- Words with a precise meaning: "at least", "business days", "each", "until". Compare them with the operators in the code.
- Refusals and limits. Tickets state them briefly, and authors miss them often.
- Existing behaviour that changed without anyone asking. Users notice this first.
- Extra scope that alters behaviour or adds risk. A small refactoring that supports the change is fine.
- Requirements outside the feature that still apply, such as accessibility, translation or retention rules the project follows.

## Raising it well

Distinguish three situations, because each needs a different answer from the author:

- **The requirement is clear and the code misses it.** This is a defect. Quote the requirement.
- **The requirement is unclear and the code picks one reading.** Ask the person who owns the requirement, and describe both readings by their effect on a user.
- **You think the requirement itself is wrong.** Say so once, separately. Do not hold the change to a requirement nobody agreed.

Do not report work the ticket explicitly leaves for later, or needs you inferred yourself.

## Example

Ticket: "A member can reserve a book that is on loan. They are told by email when it is returned. A member may have at most 5 active reservations."

| Statement | Status | Evidence |
|---|---|---|
| A book on loan can be reserved | Met | `reservations.py:30`, `test_reserve_on_loan` |
| A book on the shelf cannot be reserved | Not stated | The code allows it. Question for the ticket owner |
| Email is sent on return | Partly met | Sent from the desk route, `returns.py:52`. The self-service kiosk uses `kiosk.py:88`, which does not send it |
| At most 5 active reservations | Partly met | `reservations.py:34` counts cancelled reservations as well |

Findings:

- **Blocking:** members are not told about books returned at the kiosk. If most returns happen there, most reservations would expire unseen. Move the notification into the shared `complete_return` function that both routes call. The desk route must then stop sending its own email, or those members get two.
- **Should fix:** a member who has cancelled five reservations can never make another. Count only active ones.

Question: should reserving a book that is on the shelf be refused, or treated as a request to set it aside?
