# Libraries

Add one only when it saves more than it costs to load, learn and update.

## Components

| Library | What it gives you | Good for |
|---|---|---|
| [Reka UI](https://reka-ui.com) | Unstyled parts with keyboard behaviour built in | Product interfaces with their own look |
| [shadcn-vue](https://www.shadcn-vue.com) | Styled components copied into your project | A fast start on an app or dashboard |
| [daisyUI](https://daisyui.com) | Tailwind classes, no JavaScript | Simple pages and prototypes |

Choose one. Give anything you copy in your own shared values before you merge it.

For icons, use `@lucide/vue`. The older `lucide-vue-next` is marked as deprecated in the package registry and points to it.

## Port React code

Most published examples are for React. The design ideas transfer and the code does not. Never install React to use one component.

| React | Vue |
|---|---|
| `useState` | `ref` |
| `useMemo` | `computed` |
| `useEffect` | `watch`, `watchEffect` or `onMounted`, depending on why it was used |
| `useRef` for an element | `useTemplateRef` |
| `useCallback`, `memo` | Usually unnecessary |
| `children` | `<slot>` |
| Render prop | Scoped slot |
| Context | `provide` and `inject` |

| React package | Vue choice |
|---|---|
| `motion`, formerly `framer-motion` | `motion-v` |
| `radix-ui` | `reka-ui` |
| `sonner` | `vue-sonner` |
| `@tanstack/react-query` | `@tanstack/vue-query` |
| `react-hook-form` | `vee-validate` |
| `zustand` | `pinia` |
| `@react-three/fiber` | [TresJS](https://docs.tresjs.org), or `three` directly |

To port a component:

1. Check its licence. A public web page is not permission to copy.
2. Write down what it does, including by keyboard, before you read the hooks.
3. Carry over the markup, and rewrite the state.
4. Replace its colours, spacing and corners with your shared values.
5. Test keyboard and focus again. Ports lose these quietly.
