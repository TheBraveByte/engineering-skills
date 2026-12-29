# Token format and themes

Checked in December 2026 against the Design Tokens Community Group's
[format](https://www.designtokens.org/tr/2025.10/format/), [colour](https://www.designtokens.org/tr/2025.10/color/) and
[resolver](https://www.designtokens.org/tr/2025.10/resolver/) modules, version 2025.10.

## Status

- 2025.10 is a Final Community Group Report dated 28 October 2025, described by its authors as stable. It is not a W3C
  standard and is not on the standards track.
- A [newer draft](https://www.designtokens.org/tr/drafts/) is public and marked as a preview that should not be
  implemented.
- Tool support is uneven. For example, the [Style Dictionary documentation](https://styledictionary.com/info/dtcg/) says
  that version 4 supports the community group format, that 2025.10 is not yet fully supported, and that the work is in
  progress for version 5.

The format is worth using when several tools or platforms must read the same decisions. For one web product, CSS custom
properties with the same layers may be enough. Layers and names matter more than the file type, and moving between
formats later is mechanical if they are sound.

## Base and purpose tokens

Recommended file extensions are `.tokens` and `.tokens.json`.

```json
{
  "blue": {
    "$type": "color",
    "700": {
      "$value": { "colorSpace": "srgb", "components": [0.114, 0.31, 0.569], "hex": "#1d4f91" }
    },
    "300": {
      "$value": { "colorSpace": "srgb", "components": [0.541, 0.722, 0.941], "hex": "#8ab8f0" }
    }
  },
  "space": {
    "$type": "dimension",
    "300": { "$value": { "value": 1, "unit": "rem" } }
  },
  "color": {
    "$type": "color",
    "link": {
      "$value": "{blue.700}",
      "$description": "Text links on the default page background."
    },
    "brand-link": {
      "$value": "{color.link}",
      "$deprecated": "Use color.link. Planned for removal in version 5."
    }
  }
}
```

Details that cause errors:

- Every token needs a type, set on itself or inherited from the nearest group. Tools must not guess it.
- `dimension` takes an object with `value` and `unit`. The units are `px` and `rem`, and the unit is required even for zero.
- `duration` takes `ms` or `s`.
- Curly braces refer to a whole token. Use a JSON Pointer `$ref` to reach one property inside a value.
- `$deprecated` accepts true, false or an explanation. Prefer the explanation, naming the replacement.

## Themes

The resolver module describes sets (always included) and modifiers (chosen by context, such as a theme).

```json
{
  "version": "2025.10",
  "sets": {
    "foundation": { "sources": [{ "$ref": "foundation.tokens.json" }] }
  },
  "modifiers": {
    "theme": {
      "contexts": {
        "light": [{ "$ref": "light.tokens.json" }],
        "dark": [{ "$ref": "dark.tokens.json" }]
      },
      "default": "light"
    }
  },
  "resolutionOrder": [
    { "$ref": "#/sets/foundation" },
    { "$ref": "#/modifiers/theme" }
  ]
}
```

In a themed project the purpose tokens, such as `color.link`, move out of the base file into `light.tokens.json` and
`dark.tokens.json`, each pointing to a different base token.

Later entries win. The number of combinations is the product of all modifiers: two themes, three brands and two
densities make twelve results, and each needs checking. Add a modifier only when people need that choice.

## Why each pair needs testing

Computed with the WCAG contrast formula and cut, not rounded, to two decimals. The threshold for normal text is 4.5:1.

| Link colour | Light background `#ffffff` | Dark background `#16202b` |
| --- | --- | --- |
| `blue.700` | 8.14:1, passes | 2.02:1, fails |
| `blue.300` | 2.05:1, fails | 7.99:1, passes |

A screen that uses `blue.700` directly breaks in the dark theme. A screen that uses `color.link` gets the right value in
both, provided that each theme defines it.
