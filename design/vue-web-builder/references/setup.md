# Setup

## New project

```bash
bun create vite my-app --template vue-ts --no-interactive
cd my-app
bun install
bun add vue-router
bun add -d tailwindcss @tailwindcss/vite
bun run dev
```

Vite needs a recent [Node.js version](https://vite.dev/guide/) even when you install with Bun. Add Pinia only when unrelated components need to change the same data.

## Versions

Current in the package registry in December 2026. Major versions change how things work, so read the matching documentation rather than an old article.

| Package | Version |
|---|---|
| vue | 3.5 |
| vite | 8.4 |
| vue-router | 5.7 |
| pinia | 4.1 |
| tailwindcss | 4.3 |
| vue-tsc | 3.4 |
| vitest | 5.1 |

The Vue template sets its own TypeScript version. Keep that one unless you have checked that `vue-tsc` supports a newer release. `bun outdated` shows what has moved on.

## vite.config.ts

```ts
import { fileURLToPath, URL } from 'node:url'
import tailwindcss from '@tailwindcss/vite'
import vue from '@vitejs/plugin-vue'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [vue(), tailwindcss()],
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
})
```

TypeScript needs the same alias, in `tsconfig.app.json`:

```json
{ "compilerOptions": { "paths": { "@/*": ["./src/*"] } } }
```

Merge that into the existing file rather than replacing it.

## Type checking

Vite removes types without checking them, so a separate step has to do it:

```json
{
  "scripts": {
    "dev": "vite",
    "typecheck": "vue-tsc -b",
    "build": "vue-tsc -b && vite build",
    "preview": "vite preview"
  }
}
```

Use `-b`. The template's main `tsconfig.json` [lists no files and only points to two others](https://github.com/vitejs/vite/blob/main/packages/create-vite/template-vue-ts/tsconfig.json). Without build mode, TypeScript does not follow those references, so `vue-tsc --noEmit` can pass without checking your code.

## Screenshots

```bash
bun add -d playwright
bunx playwright install chromium
bunx playwright screenshot --viewport-size=320,800  --full-page http://localhost:4173 narrow.png
bunx playwright screenshot --viewport-size=1440,900 --full-page http://localhost:4173 wide.png
```

Port 4173 is the usual one for `bun run preview`. Check that it is your project answering: another server on the same port gives you clean pictures of the wrong site.

Pictures that load on scroll can be missing from a full-page screenshot. Scroll through the page before you treat a gap as a defect.

## Find what causes sideways scrolling

Paste this into the browser console at a narrow width:

```js
const width = document.documentElement.clientWidth
for (const el of document.querySelectorAll('body *')) {
  const box = el.getBoundingClientRect()
  if (box.right > width + 1 || box.left < -1) console.log(el, Math.round(box.right))
}
```

Items inside a deliberate scrolling area appear too. Ignore those.
