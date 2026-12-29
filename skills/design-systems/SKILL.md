---
name: design-systems
description: "Create, extend, audit or maintain a design system. Covers design tokens and how to layer them, deciding whether a component is a genuine recurring pattern or a forced abstraction, designing variants, governance and contribution, versioning, deprecation and removal. Use when adding or changing a token, shared component or variant, when teams keep building near-duplicates or overriding shared parts, when planning a theme, or when preparing a breaking change."
---

# Design systems

A design system is a set of shared decisions with a maintenance promise. The value comes from not deciding the same
thing twice. The cost is that everyone who uses a shared part is affected when it changes. Most of the judgement here is
about which decisions deserve that promise.

## When to use it

Use it when a decision will affect more than one screen or team: a new token, a shared component, a new variant, a
theme, a contribution, a release or a removal.

Do not start a system for one small product with one team. A handful of named variables and a folder of components is
enough, and extracting a system later from real screens is easier than predicting one. For designing a single screen,
`interface-design` is a better starting point.

## Inputs

- An inventory of what exists: screens, code components, repeated values and local overrides. Search the code. Do not
  rely on the documentation, which describes intent.
- Who uses the system, on which platforms, and how they receive updates.
- The accessibility target and the themes that must be supported.

## 1. Layer the tokens

A design token is a named design decision stored as data. Names matter more than values, because names are what people
depend on.

| Layer | Example | Answers | Who refers to it |
| --- | --- | --- | --- |
| Base | `blue.700` | What values exist? | The purpose layer only |
| Purpose | `color.action.background` | What is this value for? | Components and product screens |
| Component | `button.primary.background` | How does this one part differ? | That component only |

- **Why a purpose layer.** A theme changes what "action background" is, without touching any screen. If screens refer to
  `blue.700` directly, a dark theme means editing every screen. [Carbon](https://carbondesignsystem.com/elements/color/overview/)
  organises colour this way: the role stays the same and the value differs by theme.
- **Why component tokens are optional.** They pay off when a component must vary separately, for example by brand. Created
  for every property of every component, they become a second copy of the stylesheet that nobody can hold in mind.
- **Name by purpose, not appearance.** `color.text.danger` stays true when the red changes. `color.red.text` does not.
- **Pair tokens that must work together.** Define text and background as a tested pair for each theme, because contrast
  belongs to the pair and not to either colour.
- **Make a token only for a decision worth sharing.** A 37 pixel offset that aligns one illustration is not a decision
  about the product. Leave it local, with a comment.

A scale gives consistency because equal situations get equal values. It should still allow a justified exception.
Track exceptions: one is a local decision, and the same one in five places is a missing token.

For a file format, see [token format and themes](references/token-format.md). The Design Tokens Community Group
published its [first stable version, 2025.10](https://www.designtokens.org/), in October 2025. It is a community group
report and not a W3C standard, and tool support differs, so check your tools before adopting it.

## 2. Decide whether something is a component

A component is reusable because it represents a pattern that really recurs, not because two things look alike today.
Ask these questions in order:

1. **Same purpose?** Do the uses do the same job for the user?
2. **Same behaviour?** Do they share states, keyboard handling and content rules?
3. **Same reason to change?** If one changes next month, should the others change with it?
4. **Evidence?** Are there real uses, ideally in different products, and not predicted ones?

| Answers | Do this |
| --- | --- |
| Yes to all | Share it as a component |
| Same look, different purpose or reason to change | Share the tokens or a small layout primitive. Keep the parts separate |
| Same purpose, different behaviour | Find out why first. This is often an unresolved design disagreement |
| One use | Build it locally and note it. Look again when a second real use appears |

Starting point: consider sharing at the third real use. The number is a habit and not a law. A date picker with
difficult accessibility behaviour deserves sharing on the first use, because each separate copy would be a risk. A
three-line layout may never deserve it.

The reasoning is about cost. Repeated code is visible and can be merged later. A wrong abstraction collects options and
conditions until nobody can change it safely, and Sandi Metz argues that
[duplication is far cheaper](https://sandimetz.com/blog/2016/1/20/the-wrong-abstraction). GOV.UK asks contributors for
evidence that a component is [useful to many services and not a repeat of an existing
one](https://design-system.service.gov.uk/community/contribution-criteria/). In an
[interview study](https://arxiv.org/abs/2205.10713), design system leaders preferred raising components out of working
products over designing them in advance.

Signs of a forced abstraction:

- Options that only one caller uses, or that are meaningless together.
- Names that describe looks or places: `BlueBox`, `HomepageCard2`.
- Callers that override the internal styles, or a "custom content" slot that is always used.
- A change for one team that needs approval from teams who do not benefit.

To undo one, copy the shared code back into each caller, delete what that caller does not use, and see what is still
common. Then share only that.

## 3. Design the variants

- A variant is a choice with meaning: `primary`, `secondary`, `danger`. State is not a variant. Hover, focus, disabled,
  loading and error belong to every variant.
- Write a sentence on when to use each variant. If two variants have the same sentence, merge them.
- Prefer one option with named values over several yes-or-no options. `primary` plus `danger` plus `quiet` as separate
  switches allows eight combinations, most of them undefined.
- When options start to depend on each other, the component is probably two components.
- Allow composition for content. Restrict it for behaviour and accessibility, where a mistake harms users.

## 4. Document the contract

For each component record: purpose, when not to use it, variants, states, content limits, keyboard and screen reader
behaviour, responsive behaviour, the tokens it uses, its status, and its known problems. "When not to use it" prevents
more misuse than another example does.

Give every component a visible status. [USWDS](https://designsystem.digital.gov/components/lifecycle/) distinguishes
experimental, stable, use with caution, deprecated and retired. A label tells users how much to rely on something.

## 5. Govern it lightly

Governance answers who decides, on what evidence, and how fast. Write down:

- **Owners**, by role, covering design, code and accessibility.
- **Intake**: a short proposal with the user need, evidence of real uses, and what was tried with existing parts.
- **Decision and reply time.** If the answer is slow, teams will build around the system, and that is reasonable of them.
- **Outcomes**: accept, extend something existing, keep local, or decline with a reason.
- **Local exceptions**: allowed, recorded and reviewed. A growing list in one area is feedback about the system.

Match the process to the risk. A corrected value needs one reviewer. A new component needs evidence and testing. A
breaking change needs a migration plan.

## 6. Version it

[Semantic versioning](https://semver.org/) defines major, minor and patch by effect on a public interface. For a design
system, first say what the public interface is. Suggested policy, to be adjusted and published:

| Change | Release |
| --- | --- |
| Remove or rename a token, component, option or documented hook | Major |
| Change required markup, keyboard behaviour or default behaviour | Major |
| Change a value so that layouts can wrap, overflow or lose contrast | Major |
| Add a component, token or optional setting, or mark something deprecated | Minor |
| Correct a value to match the documented design, with no layout effect | Patch |

Visual changes are the hard case because nothing fails to compile. Decide by asking whether a consumer would need to look
at their screens. If so, tell them clearly even when the number does not force you to. An accessibility fix may be
visible and still urgent. Ship it with a plain note, and do not delay it to protect appearance.

## 7. Deprecate and remove

1. Confirm there is a replacement that covers the real uses. Search for those uses.
2. Mark it deprecated in code, documentation and design files, naming the replacement and the planned removal release.
3. Provide migration steps. Provide an automated change where the replacement is mechanical.
4. Track the remaining uses and help the largest or most blocked users.
5. Remove it in a major release, no earlier than announced. [GOV.UK
   Frontend](https://frontend.design-system.service.gov.uk/staying-up-to-date/) announces deprecations in any release and
   keeps breaking changes for major ones, so users can prepare.

A deprecation without a replacement is only a complaint, and one without a date is ignored. If important uses cannot
move, the replacement is incomplete. Fix it or cancel the deprecation.

## Worked example: three "cards" in an online shop

A team proposes one `Card` for the product tile, the order summary and a promotional banner. All have a border, 16 pixels
of padding and a heading.

| Question | Product tile | Order summary | Promotion |
| --- | --- | --- | --- |
| Purpose | Compare and open a product | Check costs before paying | Draw attention to an offer |
| Behaviour | Whole tile links, image, sold-out state | Rows recalculate, errors | Can be dismissed |
| Changes when | Browsing changes | Tax or delivery rules change | A campaign changes |

**Poor decision:** one `Card` with `isProduct`, `showTotals`, `dismissible`, `imagePosition` and `onRecalculate`. A change to
delivery rules now risks every product listing.

**Better decision:** share a small `Surface` that applies border, radius and padding tokens and has no behaviour. Make
`ProductTile` a component, since search, category and "recently viewed" pages use it for the same job. Keep
`OrderSummary` in checkout and the promotion in marketing pages. Record the decision and look again if a second
product needs an order summary.

## Output

A written decision (add, extend, keep local, change or remove) with evidence, the affected tokens and components, the
release type, migration steps if any, and updated documentation.

## Check the result

- Search for raw values that duplicate a purpose token, and for screens that refer to base tokens.
- Resolve every theme and test each text and background pair for contrast.
- Build a real screen with the change, without overriding anything.
- Test each component with a keyboard, a screen reader, long content and 320 CSS pixels width.
- Ask a person outside the core team to choose a variant from the documentation. If they choose wrongly, fix the words.

## Common failures

- Measuring success by the number of components. Fewer local rebuilds and overrides are better signs.
- Copying a public system's component list. It reflects that organisation's services.
- Design files and code changing separately, so neither is trusted. Release them together or state which one leads.
- Treating a compliant component as a compliant page. How parts are combined can still break accessibility.
