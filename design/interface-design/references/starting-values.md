# Starting values and their sources

Three kinds of number appear here. Treat them differently.

- **Requirement**: part of WCAG 2.2 at the level shown. Changing it changes whether you conform.
- **Published practice**: what a named public system or author uses. Good evidence that it can work, not that it suits
  your product.
- **Starting point**: a suggestion made here with no authority behind it. Change it freely.

Sources were checked in December 2026.

## Contrast

| Item | Value | Kind |
| --- | --- | --- |
| Normal text | 4.5:1 | Requirement, AA, [1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) |
| Large text (18 point, or 14 point bold, and above) | 3:1 | Requirement, AA, 1.4.3 |
| Parts needed to identify controls, states and graphics | 3:1 against adjacent colours | Requirement, AA, [1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html) |

Ratios are not rounded: `#777777` on white computes to about 4.48:1 and fails for normal text, while `#767676` reaches
about 4.54:1 and passes. Inactive controls are exempt, which is a reason to avoid disabled controls, not permission to
make them unreadable.

## Layout and targets

| Item | Value | Kind |
| --- | --- | --- |
| Narrowest supported width | 320 CSS pixels | Requirement, AA, [1.4.10](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html) |
| Pointer target | 24 by 24 CSS pixels, with exceptions for spacing, inline links and others | Requirement, AA, [2.5.8](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html) |
| Larger pointer target | 44 by 44 CSS pixels | Requirement only at AAA, [2.5.5](https://www.w3.org/WAI/WCAG22/Understanding/target-size-enhanced.html). A sensible aim for main actions on touch screens |
| Spacing scale | 0, 5, 10, 15, 20, 25, 30, 40, 50, 60 pixels on large screens, with the upper steps reduced on small ones | Published practice, [GOV.UK](https://design-system.service.gov.uk/styles/spacing/) |
| Spacing scale for a new project | 4, 8, 12, 16, 24, 32, 48, 64 pixels | Starting point |

The useful property of both scales is that the steps grow. A 4 pixel difference is visible between 4 and 8 and invisible
between 60 and 64.

## Type

| Item | Value | Kind |
| --- | --- | --- |
| Line length | No more than about 75 characters | Published practice, [GOV.UK](https://design-system.service.gov.uk/styles/layout/) |
| Line length | 45 to 90 characters, 66 as a target for long text | Published practice, [USWDS](https://designsystem.digital.gov/components/typography/) |
| Line length | Users can get 80 characters or fewer | Requirement only at AAA, [1.4.8](https://www.w3.org/WAI/WCAG22/Understanding/visual-presentation.html) |
| Line height | At least 1.5 for longer text, 1 to 1.35 for headings and short text | Published practice, USWDS |
| Body size | 19 pixels, with 16 pixels for smaller body text | Published practice, [GOV.UK](https://design-system.service.gov.uk/styles/type-scale/) |
| Number of type sizes | No more than 3 | Published practice, [Nielsen Norman Group](https://www.nngroup.com/articles/visual-hierarchy-ux-definition/). Data-heavy products often need more |
| Text resize | Usable at 200% | Requirement, AA, [1.4.4](https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html) |

[WCAG 1.4.12](https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html) lists line height 1.5, paragraph spacing 2,
letter spacing 0.12 and word spacing 0.16 times the font size. These are values your layout must survive when a user
applies them, not values you must design with.

Evidence on line length is mixed. The [2004 review by Dyson](https://gwern.net/doc/design/typography/2004-dyson.pdf)
reports faster screen reading with longer lines in most studies, no added benefit in one study at 132 characters, and a
preference for moderate lengths. Speed, understanding and preference are different goals, so say which one you chose.

## Response time and feedback

| Wait | What to show | Source |
| --- | --- | --- |
| Up to about 0.1 s | Just the result. It feels immediate | [Response time limits](https://www.nngroup.com/articles/response-times-3-important-limits/) |
| 0.1 to 1 s | Usually nothing extra. The delay is noticed but the train of thought survives | Same |
| Over 1 s | A sign that work is happening | Same |
| 2 to 10 s | A spinner for one region, or a skeleton for a whole page | [Skeleton screens](https://www.nngroup.com/articles/skeleton-screens/) |
| Over 10 s | Progress, an estimate, and a way to stop | Response time limits |

The three limits come from research published in 1968 and 1991 and concern human attention, not hardware, which is why
they are still cited. They are orders of magnitude, not exact cut-offs.

For web pages, [Core Web Vitals](https://web.dev/articles/vitals) set "good" at the 75th percentile of visits: largest
contentful paint within 2.5 s, interaction to next paint of 200 ms or less, and cumulative layout shift of 0.1 or less.
Design affects all three: a large lead image, a heavy interaction, or a banner inserted above the text.

## Motion

| Use | Value | Source |
| --- | --- | --- |
| Small feedback, such as a toggle | About 100 ms | [Animation duration](https://www.nngroup.com/articles/animation-duration/) |
| Larger change, such as a dialog | 200 to 300 ms | Same |
| Point where it starts to drag | 500 ms | Same |
| A published duration set | 70, 110, 150, 240, 400 and 700 ms | [Carbon](https://carbondesignsystem.com/elements/motion/overview/) |

Larger movements need longer, and leaving can be quicker than arriving because attention has already moved on. The two
sources do not agree exactly. That shows the values are judgement, so test them on a slow device.

Moving content that starts by itself, lasts more than five seconds and sits beside other content needs a way to pause,
stop or hide it ([WCAG 2.2.2](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html), level A).
