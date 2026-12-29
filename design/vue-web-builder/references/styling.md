# Styling

## Shared values

Tailwind CSS 4 is [configured in CSS](https://tailwindcss.com/docs/theme), not in a JavaScript file:

```css
@import 'tailwindcss';

@theme {
  --font-display: 'Instrument Serif', serif;
  --font-sans: 'Inter', system-ui, sans-serif;

  --color-ink: oklch(0.18 0.01 260);
  --color-paper: oklch(0.98 0.005 90);
  --color-accent: oklch(0.55 0.19 28);

  --text-hero: clamp(2.75rem, 1.5rem + 5vw, 6rem);
  --radius-card: 1rem;
}
```

Each value creates matching classes: `--color-ink` gives `text-ink`, `bg-ink` and `border-ink`. Measure contrast for the pairs you use. The numbers above are an example, not an approved palette.

If a group of classes repeats, make a component before you reach for `@apply`.

## Dark theme

By default, `dark:` follows the system setting. To control it with a class, [redefine the variant](https://tailwindcss.com/docs/dark-mode):

```css
@custom-variant dark (&:where(.dark, .dark *));
```

Do this only if you will design and check every state in both themes. Half a dark theme is worse than none.

## Coming from version 3

| Version 3 | Version 4 |
|---|---|
| `theme.extend` in a config file | `@theme` in CSS |
| `@tailwind base` and the others | `@import 'tailwindcss'` |
| A PostCSS plugin | `@tailwindcss/vite` |
| A `content` list | Files are found automatically |
| `darkMode: 'class'` | `@custom-variant dark` |

## Type

- Use one scale and name every step. A ratio near 1.25 suits dense screens, and 1.333 or more suits reading.
- Use one or two families. A third needs a reason.
- Keep body lines to about 60 to 75 characters: `max-w-[65ch]`.
- Tighten line height and letter spacing as text gets bigger.
- Combine `rem` with `vw` in `clamp()`, as above. Text sized only in `vw` does not grow when someone zooms.
- Preload only the font used at the top of the page.

## Small screens

Write the small layout first, then add `sm:`, `md:` and `lg:`. Many grids need no breakpoint:

```html
<div class="grid grid-cols-[repeat(auto-fit,minmax(min(18rem,100%),1fr))] gap-6">
```

The `min()` stops a column being wider than a narrow screen.

These often reach production:

- a long word, address or fixed width that causes sideways scrolling
- something that appears only on hover, which touch users cannot reach
- `100vh`, which can be taller than the visible area on a phone. Use `100dvh` or `100svh`
- inputs with text under 16 pixels, which make iOS zoom in
- a fixed bar under the phone's home indicator. Add `env(safe-area-inset-bottom)`
- `position: sticky` inside a parent with `overflow: hidden`

Make touch targets about 44 pixels where you can. The [minimum in WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html) at level AA is 24, with exceptions.
