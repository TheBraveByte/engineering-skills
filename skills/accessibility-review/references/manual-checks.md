# Manual checks

Checked in December 2026. Criteria link to the W3C's explanatory pages, which are informative. The
[standard itself](https://www.w3.org/TR/WCAG22/) is what counts.

## Expected keys

From [WebAIM's keyboard guide](https://webaim.org/techniques/keyboard/) and the
[ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/).

| Component | Expected behaviour |
| --- | --- |
| Link | Enter follows it |
| Button, disclosure | Enter or Space activates it |
| Checkbox | Space toggles it |
| Radio group | Tab enters and leaves. Arrow keys move and select |
| Tabs | Tab enters on the active tab. Arrow keys move between tabs. Space or Enter activates if movement does not |
| Combobox | Down arrow moves into the list. Enter accepts. Escape closes the list |
| Modal dialog | Focus moves inside and Tab cycles within. Escape closes. Focus returns to the control that opened it, or to a logical place if that control is gone |
| Slider | Arrow keys change the value. Home and End go to the limits |

The guide describes conventions and is not a standard. A different key pattern is not automatically a WCAG failure, but it
needs a reason, because people arrive with habits. The guide also says that its examples need testing with assistive
technology before production use.

A native `dialog` element opened with `showModal()` provides focus movement, an inert background and Escape in the browser. A
custom dialog has to build all of it.

## Screen reader commands

| Action | NVDA | JAWS | VoiceOver on macOS |
| --- | --- | --- | --- |
| Start | Ctrl + Alt + N | From its shortcut | Command + F5 |
| Stop speaking | Ctrl | Ctrl | Control |
| Read from here | NVDA + Down | JAWS + Down | VO + A |
| Next heading | H | H | VO + Command + H |
| Next form field | F | F | VO + Command + J |
| Next landmark | D | R | Use the rotor |
| List of elements | NVDA + F7 | JAWS + F6 for headings, F7 for links, F5 for form fields | VO + U |

VO means Control + Option. Add Shift to most single-letter commands to go backwards. Sources: WebAIM's pages for
[NVDA](https://webaim.org/articles/nvda/), [JAWS](https://webaim.org/articles/jaws/) and
[VoiceOver](https://webaim.org/articles/voiceover/). The NVDA and JAWS pages were last updated in 2020, so confirm an
unexpected result in the product's own documentation.

In Safari, turn on keyboard access to all page items before testing, or Tab will skip links.

## What to listen for

- Name, role and state for each control: "Email, edit, required", not "edit".
- Visible label and spoken name that match. Voice control users say what they see.
- Changes announced once. Repeated or interrupting messages are also a fault.
- Decorative images silent, informative ones described by their purpose on this page.
- Table cells read with their headers.

For live messages, include an empty status region in the initial markup and then change its text. Screen readers generally
announce changes to a region, so one that is added together with its message
[may stay silent](https://developer.mozilla.org/en-US/docs/Web/Accessibility/ARIA/Guides/Live_regions).

## Criteria that need human judgement

This is a working list, not the full standard.

| Question | Criterion | Level |
| --- | --- | --- |
| Does structure in the code match structure on screen? | [1.3.1](https://www.w3.org/WAI/WCAG22/Understanding/info-and-relationships.html) | A |
| Is colour ever the only cue? | [1.4.1](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) | A |
| Can everything be done by keyboard? | [2.1.1](https://www.w3.org/WAI/WCAG22/Understanding/keyboard.html) | A |
| Can focus always leave? | [2.1.2](https://www.w3.org/WAI/WCAG22/Understanding/no-keyboard-trap.html) | A |
| Can time limits be extended? | [2.2.1](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html) | A |
| Are errors identified in text? | [3.3.1](https://www.w3.org/WAI/WCAG22/Understanding/error-identification.html) | A |
| Is hover or focus content dismissible, hoverable and persistent? | [1.4.13](https://www.w3.org/WAI/WCAG22/Understanding/content-on-hover-or-focus.html) | AA |
| Do headings and labels describe their topic? | [2.4.6](https://www.w3.org/WAI/WCAG22/Understanding/headings-and-labels.html) | AA |
| Is focus visible? | [2.4.7](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible.html) | AA |
| Are known corrections suggested? | [3.3.3](https://www.w3.org/WAI/WCAG22/Understanding/error-suggestion.html) | AA |
| Are status messages exposed? | [4.1.3](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html) | AA |

## New in WCAG 2.2

Older checklists omit these. Success criterion 4.1.1, Parsing, was
[removed](https://www.w3.org/WAI/standards-guidelines/wcag/new-in-22/), so stop reporting it against 2.2.

| Criterion | Level | Check |
| --- | --- | --- |
| 2.4.11 Focus not obscured (minimum) | AA | Focused item is never entirely hidden by other page content |
| 2.4.12 Focus not obscured (enhanced) | AAA | No part of it is hidden |
| 2.4.13 Focus appearance | AAA | Indicator is large enough and changes by at least 3:1 |
| 2.5.7 Dragging movements | AA | A single-pointer way exists without dragging |
| 2.5.8 Target size (minimum) | AA | 24 by 24 CSS pixels, or a listed exception applies |
| 3.2.6 Consistent help | A | Repeated help appears in the same relative order |
| 3.3.7 Redundant entry | A | Earlier answers are filled in or selectable |
| 3.3.8 Accessible authentication (minimum) | AA | No memory test or puzzle without an allowed alternative |
| 3.3.9 Accessible authentication (enhanced) | AAA | As above, with fewer exceptions |

## Wider device coverage

For a public service, the UK government's
[testing guidance](https://www.gov.uk/service-manual/technology/testing-with-assistive-technologies) adds magnification,
speech recognition and mobile screen readers to desktop screen readers. It was last updated in 2022. Use its range of
technologies and take versions from current usage.
