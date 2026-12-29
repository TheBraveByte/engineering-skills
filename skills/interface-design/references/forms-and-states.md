# Forms and states

## Forms

**Ask less.** Every question costs effort and invites an error. For each field, name who uses the answer and what
happens without it. If nobody can say, remove the field.

**Group by the person's thinking, not the database.** One question per page helps people concentrate on that question,
which is why [GOV.UK recommends it](https://design-system.service.gov.uk/patterns/question-pages/). It suits tasks people do
rarely. A clerk entering 200 similar records a day is better served by one compact form with a predictable tab order.

**Keep labels visible, above the field.** Text placed inside the field disappears while typing, can be mistaken for an
answer and [removes the means of checking one's work](https://www.nngroup.com/articles/form-design-placeholders/). Put
format help between the label and the field, where it is read before typing.

**Let the field suggest the answer.** A postcode field should be about as wide as a postcode. Set the matching keyboard
and autocomplete purpose. Accept spaces and punctuation in numbers and remove them yourself.

**Do not ask twice.** Information already given in the same process should be filled in or selectable
([WCAG 3.3.7](https://www.w3.org/WAI/WCAG22/Understanding/redundant-entry.html), level A).

**Allow paste and password managers at sign-in.** Blocking them makes people memorise or transcribe
([WCAG 3.3.8](https://www.w3.org/WAI/WCAG22/Understanding/accessible-authentication-minimum.html), level AA).

### When to validate

Published guidance differs, and the difference is useful:

- [GOV.UK](https://design-system.service.gov.uk/patterns/validation/) validates on submission, not when leaving a field.
  This suits short pages and people who move around before answering.
- [Nielsen Norman Group](https://www.nngroup.com/articles/error-message-guidelines/) also warns against early errors, but
  accepts live checks for error-prone input.

Decide by asking whether the person can finish correctly without immediate feedback. A new password with rules, or a
username that may be taken, benefits from feedback while typing. A name does not. Never show an error for a field the
person has not had a chance to complete. Always validate on the server as well.

### Writing an error

Say what is wrong and how to fix it, in the words of the label.

| Poor | Better | Why |
| --- | --- | --- |
| Invalid date | Return date must be after 12 May 2027 | Names the field and the rule |
| This field is required | Enter your library card number | Says what to do |
| Card number incorrect!! | Library card numbers have 8 digits. You entered 7 | Shows the difference, without blame |

Put the message beside the field and connect it in code. On longer forms, add a summary at the top, move focus to it and
link each item to its field ([GOV.UK error summary](https://design-system.service.gov.uk/components/error-summary/)).
Keep every answer, right or wrong.

For legal, financial or data-changing submissions, make the action reversible, checked, or reviewable first
([WCAG 3.3.4](https://www.w3.org/WAI/WCAG22/Understanding/error-prevention-legal-financial-data.html), level AA).

### Disabled buttons

A disabled submit button does not explain itself, usually has poor contrast and may be skipped by keyboard users. Prefer
an enabled button that explains what is missing. Disable when the action truly cannot apply and the reason is written
next to it. To stop double submission, show that the first press was accepted and protect the server as well.

## States

### Empty

There are several kinds, and they need different words:

| Kind | Example | What to offer |
| --- | --- | --- |
| Nothing yet | No saved books | What will appear here and how to add the first |
| No match | A search with no results | The search terms, a way to loosen filters, near matches |
| All done | No requests waiting | Say so plainly. No action is needed |
| Not allowed | A list the role cannot view | Say that it is restricted, and who can grant access |
| Failed | The list did not load | An error, not an empty message. "No bookings" is false if the request failed |

### Loading

Choose by expected wait and by scope, using the table in [starting values](starting-values.md). In addition:

- Delay the indicator slightly so fast responses do not flash. Starting point: 300 to 500 ms.
- Reserve the final size of the region. Content that jumps makes people press the wrong thing.
- Keep existing content visible during a refresh and mark it as updating. Do not replace useful data with a blank.
- Announce completion to screen readers without moving focus, using a status region that was already in the page
  ([WCAG 4.1.3](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html), level AA).

### Error outside a form

State what failed, what is safe, and what to do next. Offer a retry only if retrying can help. Keep the failure as small
as its cause: if recommendations fail to load, the shopping basket should still work.

### Success

Confirm in proportion to the consequence. A saved preference needs a small inline "Saved". A booking needs a page with
the reference, what happens next and when, and how to change it. Do not put information people must keep in a message
that disappears.

### Partial, stale and overfull

- Partial: show what loaded and label what did not.
- Stale: show when the data was last updated if acting on old data would cause harm.
- Overfull: decide in advance whether to wrap, truncate with access to the full text, or page. Never cut off a price,
  a dosage, a date or the part of a name that tells two items apart.
