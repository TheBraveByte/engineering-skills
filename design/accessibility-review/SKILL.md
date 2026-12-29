---
name: accessibility-review
description: "Review a page, component or flow for accessibility with a practical sequence of automated, keyboard, zoom and reflow, contrast and screen reader checks, then report findings by effect on people and by WCAG 2.2 criterion. States what automated tools cannot detect and what a review cannot claim. Use before release, after an interface change, when a complaint or audit arrives, or when someone says a page is accessible because a tool found no errors."
---

# Accessibility review

Find the barriers that stop people from completing a task, and report them so that they can be fixed. The method combines
several checks because each one is blind to something the others see.

## When to use it

Use it for a page, component or flow that runs in a browser. It also works on a prototype, with the gaps stated.

It does not produce a legal opinion, and a short review does not prove conformance. For a formal evaluation use
[WCAG-EM](https://www.w3.org/WAI/test-evaluate/conformance/wcag-em/), whose second version was published in July 2026 and
covers digital products beyond websites.

## Inputs

- The tasks people must complete, with test accounts and data that reach every state.
- The target. If none is given, use WCAG 2.2 level AA and say so. WCAG 3 is still an
  [incomplete draft](https://www.w3.org/WAI/standards-guidelines/wcag/wcag3-intro/), so it is not a target.
- Supported browsers and devices, and any known barriers.

## What automated tools can and cannot tell you

Tools are good at facts present in the code: a missing name, a computed contrast ratio, an invalid attribute. They cannot
judge meaning. A tool can see that an image has alternative text, not that the text says "image1" where it should give the
opening hours. It can see that a control is focusable, not that the focus order makes sense.

Coverage figures vary because they count different things:

- In a [2017 test by the UK Government Digital Service](https://accessibility.blog.gov.uk/2017/02/24/what-we-found-when-we-tested-tools-on-the-worlds-least-accessible-webpage/),
  a page was built with 143 barriers. The best single tool found 41%, including its suggestions for manual inspection. All
  the tools together missed 29%.
- [Deque](https://www.deque.com/automated-accessibility-coverage-report/), which makes a testing tool, reports that automated
  tests found 57% of issues in first audits of its customers. This counts individual issues, so common ones such as low
  contrast weigh heavily. It does not mean 57% of the criteria can be automated.

So a clean automated result means "no detectable errors of these types". It never means "accessible". It is still worth
running first: it is cheap and catches common faults. In February 2026
[WebAIM's survey of a million home pages](https://webaim.org/projects/million/) detected failures on 95.9% of them.

## Procedure

Work in this order. Each step removes noise from the next, and the slowest needs a page that is already usable.

### 1. Choose the sample

Take complete tasks, not only single pages. WCAG conformance applies to
[whole pages and complete processes](https://www.w3.org/WAI/WCAG22/Understanding/conformance), so an accessible search
with an unusable checkout does not pass. Include one of each template, the forms, the error states, dialogs, and
anything custom-built. List what you left out.

### 2. Run an automated check

Run one engine, such as axe-core, on every state and not only on first load: menu open, form with errors, dialog open, each
theme. Confirm each result by hand. Review the "needs review" or "incomplete" items too, since these are cases the tool
could not decide. A second engine may find more, but time is usually better spent on step 3.

### 3. Use only the keyboard

Put the mouse away and complete the task.

- Can you reach and operate everything, in an order that follows the meaning?
- Can you always see where focus is, and is it never fully hidden behind a sticky header, banner or chat button?
- Does focus move into a dialog, stay there while it is open, and return to a sensible place afterwards?
- Can you leave every component?
- Do custom widgets use the expected keys? See [manual checks](references/manual-checks.md).

This step comes early because a control that fails here usually also fails with a screen reader, switch or voice input.

### 4. Zoom, reflow and spacing

- Zoom to 200%. Text must remain complete and usable.
- Set a window 1280 CSS pixels wide and zoom to 400%, which gives the equivalent of 320. Only content that needs two
  dimensions, such as a map or data table, may need sideways scrolling.
- Apply the text spacing values from [WCAG 1.4.12](https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html). Look for
  cut or overlapping text.
- Rotate a phone or tablet. Neither orientation should be blocked.

### 5. Check colour, contrast and motion

- Measure text at 4.5:1, or 3:1 when large, and control boundaries, icons and state indicators at 3:1. Test hover, focus,
  selected, error and placeholder states in each theme. Do not round up.
- Over images and gradients, measure the worst spot. Tools often cannot decide these cases.
- View in greyscale to find meaning carried by colour alone.
- Turn on the system's forced colours mode. Shadows are removed and colours replaced, so
  [states drawn only with `box-shadow` or background colour disappear](https://developer.mozilla.org/en-US/docs/Web/CSS/@media/forced-colors).
- Turn on reduced motion. Look for automatic movement that cannot be paused and for flashing.

### 6. Use a screen reader

Test at least one desktop and one mobile combination. Choose from your own usage data if you have it. Otherwise, a starting
point is NVDA with Chrome or Firefox (free on Windows) and VoiceOver with Safari on iOS. In
[WebAIM's 2026 survey](https://webaim.org/projects/screenreadersurvey11/), JAWS with Chrome was the most common pairing at
31.2%, followed by NVDA with Chrome at 17.3%. The survey notes that its sample was not controlled.

1. Read the page title and list the headings. 67.8% of the survey's respondents start with headings on a long page, so
   the list should make sense by itself.
2. Move through landmarks, links, buttons and fields. Each needs a name that is clear without its surroundings.
3. Complete the task without looking at the screen. Note anything you had to look up.
4. Cause an error, a loading delay and a success. Each must be announced without you searching for it.

Separate three causes of odd behaviour: a fault in the page, a gap in browser or screen reader support, and your own
inexperience. Repeat it in a second combination before blaming the page.

### 7. Read it as a person

Automated checks and device tests miss confusion. Are instructions given before they are needed? Are labels and link texts
specific? Is anything timed? Must people remember something from an earlier step, or solve a puzzle to sign in?

## Decide the severity

Rank by effect on the task, not by criterion level. A level A failure in a decorative footer can matter less than a level AA
failure on the payment button.

| Severity | Meaning |
| --- | --- |
| Blocker | Some people cannot complete the task, or it can cause harm, such as flashing |
| Serious | They can complete it only with great effort, guessing or help |
| Moderate | Noticeable difficulty with a reasonable way round |
| Minor | Small friction, or a technical failure with little effect |

Keep conformance as a separate column. An issue can be serious without failing any criterion. Report it, and do not invent
a criterion for it.

## Worked example: filters on a library catalogue

Illustrative findings from one flow: search, filter by branch, reserve a book.

| Finding | Found by | Effect | Criterion | Severity |
| --- | --- | --- | --- | --- |
| Reserve button contains only an icon and has no name | Automated | Announced only as "button". People cannot tell what it does | 4.1.2, A | Blocker |
| Fixed "Compare" bar fully covers focused results | Keyboard | Keyboard users lose their place | 2.4.11, AA | Serious |
| "12 results" updates silently after filtering | Screen reader | People do not know the filter worked | 4.1.3, AA | Serious |
| Availability shown only by a green or red dot | Greyscale | People who cannot tell the colours apart may travel for an unavailable book | 1.4.1, A | Serious |
| Page scrolls sideways at 400% zoom because the filter row does not wrap | Zoom | Every line needs sideways scrolling | 1.4.10, AA | Serious |

One of the five was found automatically.

Poor finding: "Filter is not accessible. Fix ARIA."

Better finding: "After choosing a branch, the result count changes but NVDA with Chrome announces nothing. Steps: search
'gardens', press Space on 'North branch'. Expected: '12 results' is announced and focus stays on the checkbox. Cause: the
count is ordinary text. Fix: keep a status region in the page from the first load and update its text."

## Output

1. Scope: tasks, pages, states, date, target.
2. Methods: tools with versions, browsers, screen readers, zoom levels. Say what was not tested.
3. Findings: steps, expected and actual result, who is affected, criterion if any, severity, suggested fix.
4. Repeated faults, traced to the shared component. One fix there may remove many findings.
5. Conclusion worded to match the evidence: "No blockers found in these three tasks with these methods".

## Check the result

- Another person can reproduce each finding from its steps.
- Each criterion was opened and really covers the finding.
- Every fix was retested with the method that found it. ARIA fixes were tested with a screen reader, because
  [incorrect ARIA is worse than none](https://www.w3.org/WAI/ARIA/apg/practices/read-me-first/).
- Nothing claims conformance beyond the sample.

Add an automated check to the build to catch regressions, and repeat the manual steps when interaction changes. Where
possible, include disabled people in usability research.
[W3C guidance](https://www.w3.org/WAI/test-evaluate/involving-users/) explains why: they find problems that a conformance
check does not, although a few participants cannot represent everyone.

## Common failures

- Reporting a tool score as the result.
- Adding ARIA to a generic element when a native button, link or field would do.
- Testing only the first load, so dialogs and errors stay unseen.
- Treating an AAA criterion as an AA requirement. Focus appearance (2.4.13) and 44 pixel targets (2.5.5) are AAA.
- Fixing one page when the fault is in a shared component.

## References

[Manual checks: keys, screen reader commands and a criteria list](references/manual-checks.md)
