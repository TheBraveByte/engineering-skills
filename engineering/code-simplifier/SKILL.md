---
name: code-simplifier
description: "Simplify code that already works, without changing what it does: flatten control flow, remove dead or duplicated code, clarify names, and undo abstractions that do not pay for themselves. Covers setting the scope, proving behaviour is unchanged, and knowing when to leave code alone. Use before committing recent changes, or when asked to clean up, simplify or tidy a file, a function or a diff."
---

# Code simplifier

The aim is code that the next reader understands sooner, with identical behaviour. Fewer lines is a common result and not the goal.

This is refactoring in the strict sense: [changing internal structure without changing external behaviour](https://refactoring.com/), in small steps that each leave the code working. If you find a bug on the way, report it or fix it as a separate change. Mixing the two makes both harder to review, and hides the fix from anyone reading the history.

Do not use it for formatting that a tool can apply, for performance work, or for code about to be deleted.

## 1. Set the scope

Default to the code changed recently: uncommitted work, or the current branch compared with its base. Go wider only when asked. A tidy-up across untouched files buries the real change and causes merge conflicts for others.

Leave these alone:

- Generated files. Change their source.
- Vendored code and migrations that have already been applied.
- Public names, signatures, serialized field names, error codes and log fields that something may parse.

Read the project's conventions first. Its limits on nesting, function length and parameters replace any numbers here.

## 2. Establish what must stay the same

1. Run the existing tests and linter before you touch anything. Note what already fails.
2. Check that the tests exercise the lines you intend to change. Break one line on purpose if you are not sure, then restore it.
3. If nothing covers them, write a test that records the present behaviour, including behaviour that looks odd. If you cannot, limit yourself to steps a tool can guarantee, such as an automated rename.

Look at the history of anything strange before removing it. A redundant-looking check may be the fix for an old incident. If you cannot find a reason, ask, or leave it and say so.

## 3. Simplify in small steps

Work in this order, because early steps often make later ones unnecessary. Run the tests after each.

| Look for | Do | Leave it when |
|---|---|---|
| Code that never runs, unused parameters, commented-out blocks | Delete it. History keeps it | It is reached by reflection, configuration or an outside caller |
| Deep nesting | Return early for the exceptional cases, so the main path is not indented | The branches are equal alternatives, which read better side by side |
| A name that needs a comment | Rename it | It is public or serialized |
| An unexplained number or string | Name it after its meaning | It is obvious in place, such as `/ 2` for a midpoint |
| A long function mixing separate jobs | Split it where you can name each part honestly | The parts would share many variables and must be read together anyway |
| The same logic in several places | Share it, if the copies must always change together | They only look alike today. Two copies are often fine |
| A wrapper that only passes calls on, an option nobody sets, an interface with one implementation | Inline it | It marks a boundary the project keeps on purpose, or tests depend on it |
| A comment that repeats the code | Delete it | It explains why, or warns about something surprising |

Before extracting shared code, wait until you have about three real uses. A wrong shared function costs more than repetition, because each new caller adds another condition to it. When you meet one like that, [copy it back into its callers](https://sandimetz.com/blog/2016/1/20/the-wrong-abstraction), delete what each does not need, and see what is truly common.

Do not add anything for the future: no new options, compatibility layers or extension points. Do not move logic across the project's layers. That is a design change and needs its own discussion.

## 4. Watch for changes that only look equivalent

| Rewrite | What may change |
|---|---|
| `x if x is not None else d` to `x or d` | `0`, `""` and `[]` now become the default |
| Reordering conditions joined by `and` or `or` | A guard no longer protects the check after it, or a side effect is skipped |
| A loop to a pipeline | An early exit becomes a full pass. A lazy sequence runs later, twice or never |
| Merging two `catch` blocks | An error that used to propagate is now swallowed |
| Sequential calls to parallel ones | Order, load and partial failure. This is not a simplification |
| Combining two queries or removing a transaction | What other users can see in between |
| Rearranging decimal or floating-point arithmetic | The rounding |
| Replacing a list with a set | Order and duplicates |

## 5. Check the result

- The same tests pass as before, with no assertion edited to suit the new code. If a test had to change, either it was tied to internals or the behaviour moved. Find out which.
- Read the diff once as a stranger. Is each part easier to follow, or only shorter?
- Undo any step you cannot justify in a sentence.
- Keep the clean-up in its own commit, apart from functional changes.

Report what you simplified, how you checked that behaviour is unchanged, what you left alone and why, and any bugs you noticed but did not fix. "Nothing worth changing" is a valid result.

## Example

Before:

```python
def overdue_notice(loan, now):
    result = None
    if loan is not None:
        if loan.returned_at is None:
            if loan.due_at < now:
                days = (now - loan.due_at).days
                if days > 14:
                    result = "final"
                else:
                    result = "reminder"
    return result
```

Good:

```python
FINAL_NOTICE_AFTER_DAYS = 14

def overdue_notice(loan, now):
    if loan is None or loan.returned_at is not None or loan.due_at >= now:
        return None
    days_overdue = (now - loan.due_at).days
    return "final" if days_overdue > FINAL_NOTICE_AFTER_DAYS else "reminder"
```

The cases that need no notice leave first, the number has a name, and every input gives the same answer as before.

Poor:

```python
def overdue_notice(loan, now):
    days = (now - loan.due_at).days if loan and not loan.returned_at else 0
    return None if days <= 0 else ("reminder", "final")[days > 14]
```

It is shorter and harder to read, and it changes behaviour: a loan that is five hours overdue has `days == 0`, so the member no longer gets a reminder. A test written only for whole days would not notice.

## Common failures

- Compressing clear code into one dense expression.
- Extracting a function used once, so the reader has to jump away and back.
- Applying personal style to a file that follows a different, consistent one.
- Removing a "pointless" check without finding out why it was added.
- Growing a small clean-up until nobody can review it.
