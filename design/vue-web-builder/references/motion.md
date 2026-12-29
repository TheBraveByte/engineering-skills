# Motion

Motion should show where something came from, what changed, or that an action worked. If it does none of these, leave it out.

## Timing

Starting points, to adjust by eye:

| What | Duration |
|---|---|
| Press, hover, toggle | 120 to 200 ms |
| Something enters or leaves | 200 to 400 ms |
| A whole section changes | 400 to 600 ms |

Start fast and settle gently when something enters: `cubic-bezier(0.22, 1, 0.36, 1)`. Leave faster than you arrive. Delay grouped items by 40 to 80 ms each and stop after about six, or the last one arrives late.

## What to animate

Prefer `transform` and `opacity`. Properties such as `width`, `height` and `top` make the browser work out the layout again on each frame. To open a panel of unknown height, moving `grid-template-rows` from `0fr` to `1fr` works widely. It still causes layout work, so keep the panel small.

## Do not hide the main content

The biggest thing at the top of the page must paint at once. If a headline or picture waits for an animation, [the main content appears later](https://web.dev/articles/optimize-lcp). Start reveals below the first screen.

Make content visible by default, and hide it only once the script that reveals it is running. Otherwise one failed script leaves an empty page.

## Reduced motion

People who ask for [reduced motion](https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-reduced-motion) need a complete page, not a broken one:

- reveals show their content at once
- pinned chapters become ordinary sections
- smooth scrolling and background loops do not start
- a 3D scene shows one good frame

A CSS rule does not stop movement driven by JavaScript. Check the setting there as well.

## Smooth scrolling

`scroll-behavior: smooth` on the page [also affects scrolling started by a script](https://developer.mozilla.org/en-US/docs/Web/CSS/scroll-behavior). In stepped tests this can make reveals miss their moment and leave gaps in screenshots. If you want smooth links, ask for it when the link is used, and only when reduced motion is off.

## Choose a tool

| Need | Use |
|---|---|
| Something enters, leaves or moves in a list | Vue's own [`<Transition>`](https://vuejs.org/guide/built-ins/transition.html) and `<TransitionGroup>` |
| Springs, gestures, layout changes | [`motion-v`](https://motion.dev/docs/vue) |
| A sequence with many overlapping steps | GSAP. Read its [licence](https://gsap.com/standard-license), which is not an open source one |
| 3D that explains something | `three` or TresJS, loaded only when needed |

Start at the top and stop at the first row that works.

GSAP needs to be cleaned up. A [context](https://gsap.com/docs/v3/GSAP/gsap.context%28%29/) undoes only what this component created:

```ts
import gsap from 'gsap'
import { onMounted, onUnmounted, useTemplateRef } from 'vue'

const root = useTemplateRef<HTMLElement>('root')
let context: gsap.Context | undefined

onMounted(() => {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return
  context = gsap.context(() => {
    gsap.from('.step', { opacity: 0, y: 24, stagger: 0.06 })
  }, root.value!)
})
onUnmounted(() => context?.revert())
```

Do not stop every `ScrollTrigger` on the page instead: that breaks other components.

## Check it

- [ ] Interrupt it halfway. It responds.
- [ ] Turn reduced motion on. Nothing is missing.
- [ ] Turn JavaScript reveals off. The text is still there.
- [ ] Try it on an ordinary phone, not only on a fast computer.
