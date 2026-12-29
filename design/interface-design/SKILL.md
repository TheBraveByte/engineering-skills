---
name: interface-design
description: "Design or restyle a screen, page, component or flow so that people can see what matters, act on it and recover from problems. Covers visual hierarchy, layout, spacing, typography, colour, contrast, responsive behaviour, interaction patterns, forms, empty, loading, error and success states, and motion, with the reason behind each choice. Use when building or reviewing any user interface, choosing a visual direction, or explaining why a screen feels confusing or unfinished."
---

# Interface design

Produce a screen that a person can understand, use and recover from, and be able to say why each visible decision
was made. "It looks better" is not a reason. "The price is larger because people compare prices first" is.

## When to use it

Use it for a new screen, a restyle, or a review of a screen whose problem is unclear.

It is the wrong tool when the question is only whether an existing build matches its design, whether it meets an
accessibility standard, or how a shared component should be versioned. Those need a comparison, a conformance
check and a governance decision. For those, `visual-qa`, `accessibility-review` and `design-systems` are
optional next steps.

If the product already has a design system, its components and tokens come first. A private variation costs every
later reader a question: "is this different on purpose?" Depart from the system only when you can name the user need
it fails to meet, and report that need to whoever maintains it.

## Inputs

- The person, their task, and where they do it (standing at a counter, on a phone, at a desk all day).
- Real content, including the longest, the shortest and the missing versions.
- Constraints: framework, existing components, languages, accessibility target. If no target is given, use WCAG 2.2
  level AA and say that you assumed it.

If you lack content, write realistic content first. Layout decisions made around filler text fail when real names,
prices and errors arrive.

## Steps

### 1. State the task and choose a direction

Write one sentence: "[Person] needs to [do something] so that [result]." Then choose a visual direction that suits
the task, such as quiet and dense for all-day staff use, or expressive and spacious for a festival site.

- Hold one direction. Mixed directions make differences look meaningful when they are not.
- Name the one thing a visitor should remember or do. Spend visual emphasis there and be plain elsewhere.
- Judge a font, colour or effect by whether it serves the direction. A popular font or a gradient is not wrong. Using
  either because it was the default is a decision nobody made.
- Match the effort to the direction. Expressive work depends on well-made detail, and restrained work on exact spacing
  and type, because there is nothing else to look at.

### 2. Rank the content before arranging it

List everything on the screen and mark each item: needed to decide, needed to act, supporting, or removable. Remove
first. [Nielsen's eighth heuristic](https://www.nngroup.com/articles/ten-usability-heuristics/) gives the reason:
every extra unit of information competes with the relevant ones.

Then make the ranking visible using size, weight, colour value, position and space. Two principles help:

- **Make real differences obvious and remove accidental ones.** Two nearly equal sizes make people look for a meaning
  that does not exist ([MIT graphic design reading](http://web.mit.edu/6.813/www/sp18/classes/13-graphic-design/)).
- **Work in greyscale first, then add colour.** This is taught in
  [Stanford's CS 147](https://hci.stanford.edu/courses/cs147/2025/au/lectures/09-visual-design-wo-tufte.pdf). If the
  order is clear without colour, it survives colour vision differences, poor screens and theme changes.

People scan. Unformatted text gets an [F-shaped scan](https://www.nngroup.com/articles/f-shaped-pattern-reading-web-content/)
that misses content on the right and lower down. The pattern is a symptom of missing cues, not a layout to
aim for. Answer it with descriptive headings that start with the informative words.

### 3. Lay out with space, then alignment, then lines

- Space groups. Items close together are read as related, so the gap inside a group must be clearly smaller than the
  gap between groups. When a screen looks messy, check this ratio before adding borders or cards.
- Add a border or background when space alone cannot show the grouping, such as dense tables or overlapping layers.
- Reduce the number of alignment edges. Each extra edge is one more thing the eye has to explain.
- Use a spacing scale so equal relationships get equal gaps and people do not debate 14 against 15 pixels. Allow
  deliberate exceptions: an icon may need a 1 pixel optical shift, and a hero may need a gap larger than the
  scale offers. Write the reason beside the exception. If the same exception appears repeatedly, the scale is missing
  a step.

### 4. Set type for reading

- Line length: aim for a moderate measure, not a magic number. GOV.UK keeps lines to about
  [75 characters](https://design-system.service.gov.uk/styles/layout/). A
  [review of screen-reading studies](https://gwern.net/doc/design/typography/2004-dyson.pdf) found that lines of up to
  about 100 characters were often read faster, while readers preferred moderate lengths. Long reading deserves the
  moderate length. A log viewer or data table may reasonably be wider.
- Line height: longer lines need more of it, because the eye has further to travel back. Headings need less.
- Use few sizes, and separate levels by weight and space as well as size. Sizes that differ only slightly add work.
- Set sizes in units that respond to user settings. Text sized only in viewport units
  [does not grow when people zoom](https://web.dev/articles/baseline-in-action-fluid-type).

### 5. Use colour for meaning, and check it

- Give each colour a job (action, danger, selected, muted) and store it as a named variable. Reusing the action colour
  as decoration teaches people that it does not mean "you can press this".
- Never let colour be the only signal. Pair it with text, shape or position
  ([WCAG 1.4.1](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html)).
- Check text at 4.5:1 (3:1 for large text) and the parts needed to identify controls and states at 3:1, in every
  theme. These are requirements at level AA, not style advice. Ratios are not rounded up.
- Do not build a dark theme by inverting the light one. Recheck each pair: an accent that reads well on white can
  disappear on dark grey.

### 6. Decide how it adapts

- Start with the narrow, single-column order. It forces the ranking from step 2 into a sequence, which is also the
  order a screen reader or keyboard user meets.
- Add a breakpoint where the content stops working, not at a named device. Use container queries for a component that
  appears in both wide and narrow places, because its own width is what matters.
- Support 320 CSS pixels wide without two-directional scrolling, except for content that needs two dimensions such as
  maps and data tables ([WCAG 1.4.10](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html)). That width is also
  what a 1280 pixel window becomes at 400% zoom, so it is not only about small phones.
- Do not hide a feature on small screens just because it did not fit. People on phones have the same tasks.

### 7. Choose interaction patterns people already know

- Prefer native elements. A real button brings focus, keyboard activation and a role with it.
- Links go somewhere, buttons do something. Make things that act alike look alike.
- Show the result of an action where the person is looking, not only in a far corner.
- Prefer undo to "Are you sure?". People who see a dialog often learn to dismiss it without reading
  ([MIT safety reading](http://web.mit.edu/6.813/www/sp18/classes/04-safety/)). Keep confirmation for actions that are
  rare and hard to reverse, and name the consequence on the button: "Delete 12 records", not "OK".
- Reveal advanced options on request if most people do not need them, and label the control so its contents are
  predictable. Do not hide something people need every time.
- Anything done by dragging needs a click or tap alternative
  ([WCAG 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html)).

### 8. Design forms and every state

A screen is not designed until its states are. For each region, decide what appears when it is empty, loading, partly
loaded, failed, successful, forbidden and overfull. The short version:

| State | Must answer | Common mistake |
| --- | --- | --- |
| Empty | Is this normal, and what can I do? | A blank panel that looks broken |
| Loading | Is it working, and roughly how long? | A spinner that flashes for a quick response |
| Error | What happened, is my work safe, what now? | "Something went wrong" |
| Success | Did it work, and what happens next? | A message that vanishes before it is read |

Ask only for what the task needs, keep labels visible, preserve what was typed, and explain errors next to the field.
Read [forms and states](references/forms-and-states.md) for the decisions and their exceptions.

### 9. Add motion only when it explains something

Motion should show state (this opened), hierarchy (this came from that), continuity (the same item moved) or feedback
(the press registered). If removing an animation loses no information, remove it, or accept that it is decoration and
keep it brief and rare. One planned entrance on an expressive page is easier to justify than an effect on every scroll.

- Keep interface transitions short, because people wait for them again and again.
- Prefer `transform` and `opacity`. Moving elements with `top` or `left` [causes layout
  shifts](https://web.dev/articles/optimize-cls).
- Honour [`prefers-reduced-motion`](https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-reduced-motion).
  Replace large movement with a fade or an instant change, but keep the information it carried.

Sourced numbers for spacing, type, targets, contrast, timing and motion are in
[starting values](references/starting-values.md).

## Worked example: choosing an appointment time

Task: a patient on a phone needs to pick a time they can attend, then confirm it.

| Decision | Poor version | Better version and reason |
| --- | --- | --- |
| Hierarchy | Clinic logo, address, notice and slots all at similar weight | "Choose a time" and the date lead. The address is supporting text. People decide by time, then check the place |
| Layout | 40 slot buttons with equal gaps | Grouped under "Morning" and "Afternoon", with a larger gap between groups than between slots. The day can be skipped in halves |
| Unavailable slots | Shown in pale grey | Left out, with "3 earlier times are full" as text. Nobody can act on them, and pale grey is hard to read |
| Selected slot | Turns green | Filled background, a tick and the exposed selected state. Colour alone is not enough |
| Continue | Disabled with no explanation | Enabled. Pressing it with no choice shows "Choose a time" beside the slots. A disabled button cannot say what is missing |
| Slot taken meanwhile | "Error 409" | "10:20 has just been booked. The nearest free times are 10:40 and 11:00." The date and other answers stay |
| No slots | Empty panel | "No appointments on Tuesday 2 March. The next free day is Thursday 4 March", with a button to show it |
| Motion | Slots slide in one by one | None on load. The confirmation panel fades in, which shows a change of state |

## Output

Deliver working code or a specified design, plus a short decision note: the task sentence, the direction, the ranked
content, each deliberate exception with its reason, and what has not been tested.

## Check the result

1. Squint at the screen or blur a screenshot. What still stands out should be the top of your ranking.
2. View it in greyscale. The order and every state should still be clear.
3. Replace content with the longest, shortest and missing versions.
4. Try 320 CSS pixels wide, 200% text zoom and every theme.
5. Complete the task using only the keyboard, with focus visible throughout.
6. Trigger every state on purpose, including a slow and a failed request.
7. Confirm user-facing text follows the project's translation method if it has one.
8. Watch someone who has not seen it try the task. The checks above find defects. Only this shows whether the ranking
   was right.

## Common failures

- Everything is emphasised, so nothing is. Demote items before enlarging the main one.
- Cards inside cards. Usually spacing is doing too little work.
- Only the full, successful, English version was designed.
- A pattern was copied from a well-known product without its conditions. Their users, content and volume differ.
- A guideline number was treated as proof. Numbers start the work, and observed use settles it.

## References

- [Starting values and their sources](references/starting-values.md)
- [Forms and states](references/forms-and-states.md)
- [WCAG 2.2](https://www.w3.org/TR/WCAG22/) and the
  [ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/), which is informative rather than a standard
