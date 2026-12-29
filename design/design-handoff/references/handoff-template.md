# Handoff template

Copy the parts you need. An empty heading is worse than no heading, so delete what does not apply. Use "none" only when you
checked and there is none.

```markdown
# Handoff: <feature>

Design: <link or file>, version <n>, <date>
Answers for design: <role>   Answers for code: <role>   Owns content: <role>

## Task and scope
<Person> needs to <do something> so that <result>.
Included: <screens and flows>
Not included: <what someone might wrongly expect>
Labels used below: final, proposed, illustrative

## Parts
| Part | Reuse, configure, extend or new | Component and variant | Note |
| --- | --- | --- | --- |

## Layout rules
| Element | Fixed | Stretches | Wraps or scrolls | Changes at |
| --- | --- | --- | --- | --- |
Tokens: <names used>. Values without a token: <list, each with a question>

## States
| Part or region | State | Drawn, covered, described or missing | Description |
| --- | --- | --- | --- |

## Content
| Text or value | Source | Shortest and longest | At the limit | If missing | Approved by |
| --- | --- | --- | --- | --- | --- |
Formats: <date, number, currency, plural>
Languages: <list, direction>

## Assets
| Asset | File and format | Sizes | Themes | Licence | Alternative text or decorative |
| --- | --- | --- | --- | --- | --- |

## Behaviour
When <trigger>, <change>. If it succeeds, <result>, focus moves to <place>.
If it fails, <result>. On a slow connection, <result>. On a second press, <result>.
Motion: <purpose, trigger, duration, easing, reduced-motion version>

## Structure and accessibility
Heading levels: <list>
Reading and focus order: <list>
Names for icon-only controls: <list>
Announced changes: <list>

## Open questions
| Question | Owner | Needed by | Default if unanswered | Blocks? |
| --- | --- | --- | --- | --- |

## Departures from the design
| What changed | Why | Agreed by | Design updated? |
| --- | --- | --- | --- |
```

## Questions worth asking early

For the designer:

- What is the one thing this screen must get right?
- Which details may change if they are expensive, and which may not?
- What did you try and reject? This prevents it from being suggested again.
- What happens with no items, one item and a thousand?

For the developer:

- Which parts exist already, and what can they not do?
- What data is slow, missing or unreliable?
- Which detail costs far more than it appears to?
- What will you have to decide alone if nobody answers?

For the content owner:

- Which text is final, and who can change it?
- What is the longest real example, not the longest imagined one?
