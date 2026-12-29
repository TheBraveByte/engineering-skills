---
name: visual-qa
description: "Compare a built interface with its design across window sizes, content lengths, states and themes, separate real defects from acceptable or intended differences, and record what is left by its impact on users. Covers setting up a fair comparison, choosing which combinations to check, using screenshot comparison without trusting it blindly, and deciding whether the build or the design should change. Use when a build is ready to check against a design, before release, or after a change to shared styles."
---

# Visual QA

Find the differences between what was designed and what was built, and decide which ones matter. The aim is not a pixel
match. A browser lays out text differently from a drawing, and a design shows a few moments of something that has to work
in many.

## When to use it

Use it when there is something to compare against: a design file, an approved image, a written specification, a component
library page or an earlier release.

Without a reference, you are giving an opinion on the design, which is a different job (`interface-design`). This check also
does not establish accessibility. It can catch an invisible focus ring, but not a missing name.
`accessibility-review` is the optional next step for that.

## Inputs

- The reference, with its version or date, and which parts are final.
- The build: address, version, and accounts or data that reach every state.
- Recorded decisions to depart from the design. Without them you will report agreed changes as defects.
- Supported sizes, browsers, themes and languages.

## Steps

### 1. Make the comparison fair

Most false differences come from unequal conditions. Match the window size, zoom, pixel density, theme, language, data and
signed-in state. Wait for fonts and images to load. Freeze dates and random content.

Check the font first. If the build is showing a fallback font, almost every measurement will be wrong for that one reason.

### 2. Choose combinations by risk

Five sizes, four content lengths, six states and three themes make 360 combinations. Nobody checks them all well. Do this
instead:

1. Check the main task in its most common condition, completely.
2. Change **one dimension at a time** from there.
3. Add the pairs that tend to break together: longest content with the narrowest size, error state with the dark theme,
   translated text with buttons in a row.

| Dimension | Check | Why |
| --- | --- | --- |
| Size | Each designed size, a width just either side of each breakpoint, 320 CSS pixels, one very wide | Designs show the middle of a range and layouts break at its edges |
| Content | None, one item, typical, longest realistic, one long unbroken word, missing image | Designs are usually drawn with convenient content |
| State | Hover, focus, pressed, selected, disabled, loading, empty, error, success | They are often absent from the design, so they were guessed |
| Theme | Light, dark, forced colours, reduced motion | Values fixed for one theme show up in another |
| Language | One longer language, one right-to-left if supported | Short labels grow most |

On growth: figures from IBM, [published by the W3C](https://www.w3.org/International/articles/article-text-size), give an
average of 200 to 300% for English source text of up to 10 characters, and 130% beyond 70. A short button label is
therefore a greater risk than a paragraph.

### 3. Compare from structure to detail

Go in this order, because an early difference causes many later ones:

1. **Content and order.** Is everything present, correct and in the right sequence?
2. **Layout.** Alignment, columns, wrapping, what stays fixed.
3. **Type.** Family, size, weight, line height, line breaks.
4. **Space.** Gaps between groups first, then inside components.
5. **Colour and detail.** Fills, borders, radius, shadow, icons.
6. **Behaviour.** States, transitions, scrolling, and content that jumps while loading.

Read computed styles in the browser's inspector as well as looking. "The gap is 20 and the design uses the 16 step" leads
to a fix. "Spacing looks off" leads to a discussion.

When something is wrong in one place, check whether the cause is a shared token or component. Report the cause once and
list where it appears.

### 4. Use screenshot comparison for what it does well

Automated comparison finds **change** between two builds. It is weak at comparing a build with a design image, because text
rendering alone creates differences everywhere. A practical division is: a person approves the first screenshots against
the design, and the tool then watches for change.

One example, with [Playwright](https://playwright.dev/docs/test-snapshots):

```js
import { test, expect } from '@playwright/test';

for (const width of [320, 768, 1280]) {
  for (const colorScheme of ['light', 'dark']) {
    test(`product list ${width} ${colorScheme}`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      await page.emulateMedia({ colorScheme, reducedMotion: 'reduce' });
      await page.goto('/products?fixture=long-names');
      await expect(page).toHaveScreenshot({
        fullPage: true,
        mask: [page.getByTestId('live-stock')],
      });
    });
  }
}
```

- Create and compare screenshots in the same environment. The tool's documentation warns that rendering varies with the
  operating system, hardware and other factors.
- Mask what truly changes, such as a clock. Every mask is a place where defects are no longer seen.
- Keep the tolerance low. A generous one hides a lost border, which is only a few pixels.
- Look at each difference before accepting a new baseline. Accepting them all to make the build pass removes the test.

### 5. Classify each difference

| Question | If yes |
| --- | --- |
| Is it caused by rendering or by unequal test conditions? | Not a defect. Fix the setup |
| Was it agreed? | Not a defect. Make sure the design is updated |
| Is the build better, or does the design fail with real content? | Raise it with the designer. The reference may need to change |
| Does the design not cover this case? | An open question, not a developer error |
| Otherwise | A defect. Rank it |

### 6. Rank by impact, not by size in pixels

| Impact | Meaning | Example |
| --- | --- | --- |
| High | Blocks or misleads someone, or hides needed information | The price is cut off at 320 pixels |
| Medium | Slows people down, weakens the order of importance, or breaks consistency in a noticeable way | The secondary button looks like the main one |
| Low | Visible on comparison, with no effect on use | Corner radius 6 instead of 8 |

Consider reach as well. A low-impact fault in a shared button may be fixed before a medium one on a page few people see.
Two pixels can be high impact if they hide the focus ring, and forty can be low if nothing depends on them.

## Worked example: product list in an online shop

Reference: approved design, version 7. Build: test site, release candidate 2. Illustrative records:

| # | Condition | Expected | Actual | Impact | Cause and action |
| --- | --- | --- | --- | --- | --- |
| 1 | 320 wide, name of 64 characters | Name wraps to two lines, price stays visible | Price is pushed outside the tile and cut off | High | Row cannot wrap. Fix in the product tile |
| 2 | Dark theme, all tiles | "Sold out" label readable | Dark grey text on dark grey | High | Fixed colour value. Use the muted text token |
| 3 | 1280, default | "Add to basket" is the main button, "Save" is quiet | Both filled | Medium | Wrong variant on "Save" |
| 4 | 768, default | 24 between rows | 20 | Low | Local value. Use the spacing step |
| 5 | Image fails to load | Not in the design | Tile collapses and the grid jumps | Medium | Open question for the designer. Suggest a reserved area |
| 6 | 1280, default | Heading breaks after "summer" | Breaks one word later | None | Text rendering. Closed |

**Poor record:** "Product card doesn't match the design, spacing wrong on mobile."

**Better record:** "At 320 CSS pixels with a 64-character name, the price is cut off at the tile's right edge. Expected: the
price stays visible (design version 7, narrow tile). Build: release candidate 2, both themes. Impact: high, people cannot
see the cost."

## Output

- What was compared: versions, conditions covered and conditions skipped.
- Records with condition, expected, actual, impact, cause if known, and an image pair where it helps.
- Open questions for the designer, kept apart from defects.
- A short conclusion: ready, ready after the listed fixes, or not ready, with the reason.

## Check the result

- Someone else can reproduce every record from its condition alone.
- Each high or medium record was seen twice, after a reload.
- After a fix, the same condition was checked again, along with its neighbours: the next size, the other theme.
- Agreed departures were written back to the design, so the next comparison does not raise them again.

## Common failures

- Checking only the sizes drawn in the design. The breakage is between them.
- Reporting thirty symptoms of one wrong token.
- Treating the design as always right. It is a proposal that has now met real content.
- Checking a still image only. Loading, focus and scrolling are part of the build. For pages in use, a
  [cumulative layout shift](https://web.dev/articles/cls) of 0.1 or less is the published "good" level, but a single jump
  under someone's finger is still a defect.
- Listing forty low items first. The reader stops before reaching the one that matters.
