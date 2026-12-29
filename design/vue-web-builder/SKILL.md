---
name: vue-web-builder
description: "Build a website or web app with Vue 3, Vite, Tailwind CSS 4 and TypeScript, using Bun: set up the project, turn a visual direction into shared values, choose few libraries, port examples written for React, add motion that does not harm speed or access, and check the result in a browser. Use for a new Vue site, a redesign, or moving a component to Vue."
---

# Vue web builder

This method is for one stack: Vue 3 with `<script setup>`, Vite, Tailwind CSS 4, TypeScript and Bun. The advice about design values, motion and checking applies more widely, but the commands do not.

If a project already uses other tools, follow the project.

## Order of work

### 1. Settle the direction

Fill in [DESIGN.md](assets/DESIGN.md) at the root of the project and agree it before you build screens. It keeps the fifth page consistent with the first. A section still written as adjectives is not finished.

### 2. Set up

[Setup](references/setup.md) has the commands and files. Prove that the type check works before you rely on it: add a deliberate type error, watch the check fail, then remove it.

### 3. Put the values in one place

Type, colour, space, corners and shadows go into `@theme`, once. [Styling](references/styling.md) explains how.

Repeated one-off values such as `text-[13px]` are a sign that a shared value is missing.

### 4. Choose few libraries

Use one source of components, one icon set and one motion library. Mixing them gives you several visual languages and several kinds of keyboard behaviour. [Libraries](references/libraries.md) lists reasonable choices and how to port React code.

### 5. Build from the content outwards

Use real text and pictures, then layout, then components, then motion. Give every control its hover, focus, pressed and disabled states, and every view its empty, loading and error states.

### 6. Add motion last

[Motion](references/motion.md) covers what is safe to animate and what people with reduced motion get. Choose one memorable moment for each page.

### 7. Check in a browser

```bash
bun run typecheck && bun run build
bun run preview                       # test the build, not the development server
```

Then open every page at 320, 390, 768 and 1440 pixels wide, use it by keyboard, and read the console. [Setup](references/setup.md) shows how to take screenshots. `visual-qa` and `accessibility-review` go further.

## Things that go wrong in Vue

- **Focus after navigation.** A single-page app does not move focus when the page changes. Move it to the new heading, or offer a skip link as [the Vue guide](https://vuejs.org/guide/best-practices/accessibility.html) does.
- **`v-if` on the focused element.** Focus falls back to the document. Move it on purpose.
- **`<div @click>`.** It cannot be reached by keyboard. Use `<button>`.
- **Live messages.** The element with `aria-live` must exist before its text appears, so put `v-if` on the text and not on the wrapper.
- **Secrets.** Every variable that begins with `VITE_` is [placed in the public files](https://vite.dev/guide/env-and-mode). Never put a key there.
- **Work left running.** Stop timers, observers and animation frames in `onUnmounted`.

## Example

**Task:** add an events page to a library's site.

**Poor:** install a React carousel, copy its colours, and fade in every card as the page scrolls.

**Better:**

1. DESIGN.md already allows one accent colour, used only for things you can act on. So the date is not coloured, and the "Reserve" button is.
2. The list uses real events, including one with a very long title and one that is cancelled.
3. States are written before styling: no events, loading, failed to load, full, cancelled.
4. Nothing moves except the confirmation after reserving, which is the one moment that matters.
5. The check at 320 pixels shows the long title pushing the button off the screen. The row now wraps.

## Finished means

- [ ] The type check fails on a deliberate error and passes without it
- [ ] The production build was opened, on every page, at four widths
- [ ] No sideways scrolling at 320 pixels
- [ ] Every control works by keyboard, with visible focus
- [ ] Every state exists and was looked at
- [ ] With reduced motion on, nothing is missing
- [ ] No console errors, and no secret in the built files
- [ ] Anything not checked is written down

## Limits

Commands and versions were compared with official documentation and the package registry in December 2026. The project setup was not run from start to finish for this guide, so follow the current documentation where they differ.
