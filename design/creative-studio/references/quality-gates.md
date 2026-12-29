# Quality gates

Each gate passes, or you write down why it was waived. Quick factual checks come first and judgement comes last.

1. **Brief.** The result matches the position. Nothing from the cliché list appears. There is one signature moment. A failure here goes back to direction, not to spacing.
2. **Content.** Everything is real or realistic. Names, dates and prices agree between screens. The text sounds natural read aloud.
3. **States.** Empty, loading, partial, error, success, over a limit, not allowed and first use all exist and were designed. `interface-design` covers these.
4. **Accessibility.** Contrast, keyboard, focus, labels and reduced motion. An automated tool finds only part of this, so also use the piece without a mouse. `accessibility-review` has a method.
5. **The real thing.** Open every page at every size and look at it. Do not judge from the code. `visual-qa` has a method.
6. **Speed.** Measure the finished build on a slow connection. Nothing jumps as it loads.
7. **Motion.** It can be interrupted, it explains something, and it does not replay on every scroll.
8. **Print, if there is any.** Size, bleed, colour and fonts match the printer's specification, and you have looked at it on paper.
9. **Judgement.** Look again the next day. Ask someone to be harsh. The question is not whether anything is wrong, but whether you would put your name to it.

## Report

List the gates that passed, the ones waived and why, and any that failed and were not fixed. Do not report a pass for something you did not open.
