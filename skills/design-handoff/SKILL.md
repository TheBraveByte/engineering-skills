---
name: design-handoff
description: "Turn a design into code without guessing, by exchanging the information a designer and developer both need: scope, measurements and the rules behind them, states, content rules, assets, behaviour, accessibility, existing components to reuse, and open questions. Works with any design tool, an image or a paper sketch. Use when preparing a design for development, receiving one to build, estimating the work, or when a build stalls on questions the design does not answer."
---

# Design handoff

A design shows a few chosen moments. Code has to handle all the others. Handoff is the work of finding what lies between
them, deciding it with the right person, and writing it down where both sides will look.

It is a conversation that starts before the design is finished, not a file sent at the end. In a
[study of UX practitioners](https://ar5iv.labs.arxiv.org/html/2302.11845) presented at CHI 2023, 57% reported sometimes
seeing the build diverge from the design, and 26% almost always. A
[review of 45 papers](https://arxiv.org/html/2501.11748) names separate decision-making, different professional habits
and lack of mutual understanding as the main difficulties. A more precise drawing solves none of these by itself.

## When to use it

Use it from either side: to prepare a design for building, or to build from one you received. Scale it down for a small
change. A new label needs one message, not a document.

Do not use it to settle whether the design solves the right problem. If that is in doubt, stop and settle it first.
Checking the finished build is a separate step (`visual-qa`, optional).

## Inputs

- The design in whatever form exists, with a version or date.
- The codebase, its component library and its tokens or style variables.
- Someone who can answer for the design, someone who can answer for the code, and someone who owns the content.

## Steps

### 1. Agree on what is being handed over

Write down the user's task, the screens included, what is excluded, and which parts are **final**, **proposed** or
**illustrative**. Without these labels a developer will copy placeholder text faithfully and question a firm decision.

### 2. Match the design to what exists before measuring anything

Go through each part of the design and choose one:

| Choice | When | Record |
| --- | --- | --- |
| Reuse | An existing component does the job | Its name and variant |
| Configure | It fits with options it already offers | The options |
| Extend | It almost fits, and other uses would benefit | The change, and who maintains the component |
| Build new | The purpose or behaviour is different | Why the existing ones do not fit |

This comes first because it removes most of the measuring. If the button is the shared button, its padding is already
decided. When the drawing differs slightly from the shared component, ask whether that is intended. Usually it is not,
and copying it creates a private version that somebody has to maintain.

### 3. Record measurements as rules

A number in a drawing is true for one window size and one piece of text. Record the relationship that produced it.

| Drawn value | Rule to record |
| --- | --- |
| Column is 343 wide | Fills the width, with a 16 margin on each side |
| Title is 52 high | Grows with its text, up to three lines |
| Gap is 23 | Use the 24 step. The drawing is one off |
| Panel is 480 wide | Never wider than 480, and full width below that |

For each element, say what is fixed, what stretches, what wraps, what scrolls, and what happens between the drawn sizes. Use
the project's token names in place of raw values. If no token matches, that is a question and not a new token.

If all you have is an image, measure relative to something known, such as the body text size, and mark every
result as inferred. Do not report an estimate as a specification.

### 4. List the states

For each interactive part: default, hover, focus, pressed, selected, disabled. For each region that holds data: empty,
loading, partial, error, success, no permission, too much content. Mark each one **drawn**, **covered by a shared
component**, **described in words** or **missing**. A sentence is often enough, so not everything needs drawing.

### 5. Write the content rules

- Which text is final and who approves it.
- For changing text: source, shortest and longest realistic value, and what happens at the limit.
- Format of dates, numbers, currency and plurals, and what shows when a value is missing.
- Languages, including any that read right to left.
- The exact words for errors, empty states and confirmation.

"Truncate with an ellipsis" is an incomplete rule. Say after how many lines, and how a person reads the rest.

### 6. Collect the assets

For each image and icon: file, format, sizes or density, crop focus, theme versions, licence, and alternative text or a note
that it is decorative. For fonts: the weights in use, the licence for web use and the fallback. Prefer an icon already in the
project over a new export of nearly the same shape.

### 7. Describe the behaviour

Write it as cause and result: "When the person presses Reserve, the button shows progress. If it succeeds, the panel is
replaced by the confirmation and focus moves to its heading. If it fails, the panel stays and an error appears above the
button."

Cover what starts it, what changes, where focus goes, what is announced, whether it can be cancelled or undone, and what
happens on a slow connection or a second press. For motion, give its purpose, trigger, duration, easing and reduced-motion
version. The purpose lets a developer choose sensibly if the exact effect is not possible.

Also record what a drawing cannot show: heading levels, reading and focus order, names for icon-only controls, and which
element is a link and which a button.

### 8. Keep a list of open questions

Give each question an owner, a date, a **default if nobody answers**, and whether it blocks the work. The default matters:
work continues, and the assumption is visible instead of buried in code.

### 9. Walk through it together

The developer explains the design back, including states and edges, while the designer corrects. Presenting it the other
way round hides misunderstandings, because people nod. Discuss technical cost here: if one detail takes half the
effort, the designer may have a cheaper way to reach the same purpose.

### 10. Build in an order that exposes problems early

1. Structure and real content, in the correct reading order, using native elements.
2. Existing components, then layout rules from narrow to wide.
3. Tokens for colour, type and space.
4. States, using data that triggers each one.
5. Behaviour and focus, then motion.

Show the first slice early. A question found in structure costs minutes, and one found after motion costs days.

Generated or exported code from a design tool can help you read values. Do not treat it as the implementation: it describes
one drawing, and often uses fixed positions and no meaningful elements.

### 11. Close the loop

When the build departs from the design for a good reason, record the decision and update the design. Otherwise the next person
starts from a version that is no longer true.

## Worked example: "Reserve this book" panel

The design of a library catalogue shows one panel, 360 wide, with a cover, title, branch picker and button.

**Poor handoff:** a link to the file and "Panel is 360 x 512, padding 24, button #1D4F91, radius 8. Let me know if you have
questions."

**Better handoff (extract):**

| Topic | Information | Status |
| --- | --- | --- |
| Reuse | Shared `Button`, primary. Shared `Select` for the branch | Final |
| New | Reservation panel. The existing dialog blocks the page, and people need to keep browsing | Final |
| Size | 360 maximum. Full width below 480, after the book details | Final |
| Content | Titles range from 1 to 190 characters. Wrap, never cut | Final |
| Missing cover | Neutral area of the same proportion, with no text | Proposed |
| States | Drawn: default. In words: loading, reserved, already reserved, limit reached, failed. Missing: signed out | Partly open |
| Failure text | "We could not reserve this book. Nothing has changed. Try again." | Awaiting content approval |
| Focus | On success, move to the "Reserved" heading. The result is what matters next | Final |

| Open question | Owner | Needed by | Default | Blocks? |
| --- | --- | --- | --- | --- |
| What do signed-out people see? | Designer | Wednesday | Button reads "Sign in to reserve" and returns here afterwards | No |
| Can someone reserve at several branches? | Service owner | Tuesday | One branch only | Yes, it changes the data |

The first version answers what can be read from the drawing. The second answers what cannot.

## Output

A short handoff record kept beside the work, not in a chat thread. Use the [handoff template](references/handoff-template.md)
and delete the parts that do not apply.

## Check the result

- A developer who missed the meeting could build the main path and one error state from the record.
- Every visible part is marked reuse, configure, extend or new.
- Every measurement is a rule, a token or marked as inferred.
- Every state is drawn, covered, described or listed as an open question. None is silently absent.
- No question lacks an owner or a default.

## Common failures

- Measuring everything and explaining nothing. A developer can find 24 pixels but cannot find out why.
- Handing over the whole file, with abandoned ideas beside final ones. Point to the exact screens and version.
- A developer filling a gap silently. The choice may be good, but nobody knows it was made.
- Waiting for a complete specification. Start on what is final and keep the rest visibly open.
- Demanding an exact match in every browser. Agree which qualities matter, such as order, spacing steps and wrapping.
