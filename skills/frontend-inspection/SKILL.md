---
name: frontend-inspection
description: "Work out what a deployed web frontend contains from its public HTML, JavaScript, CSS and source maps: routes, features, interface text, API calls, third-party services, and anything published by mistake. Only for applications you own or are authorised to examine. Use when the source is not at hand, when documenting or migrating an existing site, or when checking what your own build exposes."
---

# Frontend inspection

A browser application sends its code to every visitor, so its public files describe much of what it does: routes, interface text, and the requests it can make. Reading them answers "what does this deployment contain" when the source is missing, or when you need to confirm what was really released.

## Scope: settle this first

Use this only on an application you own, or one whose owner has authorised you to examine it. Write down the host names covered and who gave permission. Being publicly reachable is not permission.

| In scope | Out of scope |
|---|---|
| The page itself, and the scripts, styles, fonts and maps it refers to | Guessing addresses that nothing refers to |
| Files named in the build's own manifest or chunk list | Calling API endpoints you find in the code |
| Response headers of those files | Signing in, using keys or tokens you find, or getting past any access control |
| Your own browser's network view while using the site normally | Load, scanning or fuzzing |

If a page asks for a login, blocks you, or answers 401 or 403, stop there and ask the owner. `robots.txt` is [not a form of access authorisation](https://www.rfc-editor.org/rfc/rfc9309.html), so its silence gives you no permission either.

If you have the source, read that. It is quicker and more reliable.

## Inputs

- The exact address, and the environment it belongs to. Preview addresses often change with each deployment.
- The question you want answered. "Which routes exist?" and "What do we expose?" need different reading.
- The date, and the deployment or version if it is shown.

## Steps

### 1. Save the page and its headers

```bash
mkdir -p inspect && cd inspect
curl -sSL -D headers.txt -o index.html https://app.example.org/
grep -oE '(src|href)="[^"]+\.(js|css)[^"]*"' index.html | sort -u
```

An almost empty body with a module script means the page is rendered in the browser. A body full of content means it is rendered on the server, and the HTML itself is your best source.

### 2. Fetch the entry script and list its chunks

```bash
curl -sSL -o entry.js https://app.example.org/assets/index-B7PI925R.js
grep -oE '[A-Za-z0-9_./-]+\.js' entry.js | sort -u
```

Builds usually split code by route and load the parts on demand, so chunk names often mirror routes: `loans.overdue-Ck2x.js`, `account.settings-9fQa.js`. Some builds use only hashes, in which case look inside. Common locations are `assets/` for Vite, `_next/static/` for Next.js and `_nuxt/` for Nuxt, but follow the references in the page rather than assuming.

Fetch only the chunks your question needs, one at a time.

### 3. Read for the question

| Question | Where to look |
|---|---|
| Which screens exist | Router definitions (`path:"/loans/:id"`), chunk names |
| What a feature does | Interface text and translation files, validation messages |
| Which requests it can make | Strings beginning with `/api`, base addresses, GraphQL operation names |
| What data it expects | Field names used right after a request, form schemas |
| Which third parties are used | Hosts in scripts, the `Content-Security-Policy` header, library banners |
| Which features are switched off | Flag names and the default used when the flag service does not answer |

```bash
grep -ohE '"/api/[^"]*"' *.js | sort | uniq -c
grep -ohE 'https://[A-Za-z0-9.-]+' *.js | sort | uniq -c | sort -rn
```

These patterns miss addresses built from parts, such as template strings. An empty result does not show that there are no requests.

To see behaviour, use the site normally with the browser's network view open and compare it with what the code suggests.

### 4. Check for source maps

A map links the released code to its original files and can [include the original source](https://developer.mozilla.org/en-US/docs/Glossary/Source_map). The script names it in a last-line comment or in a [`SourceMap` header](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/SourceMap).

```bash
tail -c 200 entry.js | grep -o 'sourceMappingURL=.*'
curl -sSIL https://app.example.org/assets/index-B7PI925R.js | grep -i '^sourcemap:'
```

If a map is published, tell the owner, even when your task was something else. It may be deliberate. Some frameworks [turn browser maps off in production by default](https://nextjs.org/docs/app/api-reference/config/next-config-js/productionBrowserSourceMaps) because they reveal source.

### 5. Handle anything sensitive you find

Some keys are meant to be public, such as a publishable payment key or a map key restricted to one site. Others must never be in a browser: database addresses with passwords, private keys, administrative tokens.

If you find one, **do not try it**. Record the file, the position, the kind of value and at most its last four characters. Tell the owner privately and promptly, and recommend replacing it. Removing it from the next build is not enough, because copies already exist.

### 6. Separate what you saw from what you concluded

| Poor | Better |
|---|---|
| "The app has an admin area with refunds." | "**Observed:** route `/admin/refunds` in `entry.js`. **Inferred:** a refund screen exists. **Unknown:** whether it is reachable, or whether the server allows it." |
| "Late fees are capped at 10 EUR." | "**Observed:** the text 'Late fees never exceed 10 EUR' in the English translations. **Unknown:** whether the server applies it." |

Client code shows intentions. It may be unused, switched off, left over or pointed at test data. Only the server decides prices, limits and permissions. If the base address points to a mock or staging host, say so at the top.

## Worked example

Question: does our library catalogue's staging site already contain the reservations feature?

```text
Application:  https://staging.catalogue.example.org, own team, permission: catalogue lead
Date:         2026-03-03, files last modified 2026-03-02 17:40 UTC

Observed
  entry-Dk31.js     route "/reservations" loads reservations-Xa92.js
  reservations-Xa92.js   POST "/api/reservations", text "You can reserve up to 5 books"
  entry-Dk31.js     flag "reservations", default false
Inferred
  The screen is released but hidden unless the flag is on.
Unknown
  Whether the server endpoint exists. It was not called.
Also noticed
  entry-Dk31.js.map is public. Reported to the catalogue lead.
```

## Check the result

- Every claim names a file from this deployment. Hashes change with each build, so save the files you cite.
- Someone else can repeat it with the listed commands.
- You fetched only files that the site itself refers to, on the hosts agreed at the start.

## Common failures

- Reading a cached or older deployment. Compare the entry file name with a fresh request.
- Treating a hidden button as access control. If you own the application, check the server rule in the source or in an authorised test.
- Mistaking a library's strings for the application's own features.
- Getting `index.html` back with status 200 for a missing file, which many single-page hosts do. Check the content type before reading it as JavaScript.
