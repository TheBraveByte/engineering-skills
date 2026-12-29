# Reviewing interface contracts

Question: does anything that depends on this still work, including versions already released?

A contract is whatever another program relies on: an API, an event, a file format, a command's output, a library function, a shared table, a configuration key. The author can update the consumers they know about. The review looks for the others.

## How to check

1. List what changed as seen from outside: names, types, required fields, defaults, order, status and error codes, timing.
2. Find the producers and consumers. Search for the field, route, topic and table, including in other repositories you can read. Note the ones you cannot see, such as mobile apps already installed or outside customers.
3. Test both directions. Does an old consumer accept new output? Does new code accept old input, including messages already in a queue and rows already stored?
4. Check that the specification, the code and any generated files agree. A generated file edited by hand is a finding, because the next generation removes the edit.

During a gradual deployment both directions happen at once, even inside one service.

## Usually breaking

- Removing or renaming a field, route, enum value or error code. A rename is a removal plus an addition.
- Making an optional input required, or narrowing what is accepted.
- Changing a type, unit, precision, format or time zone. Changing a value from a number to a string.
- Returning null or omitting a field that was always present.
- Changing a default: page size, sort order, filter. [Google's compatibility guidance](https://google.aip.dev/180) treats changed defaults as breaking, and warns that behaviour can break users even when it was never documented.
- Adding pagination to a list that used to return everything. Old clients will take the first page for the whole.
- A different status or error code for an existing case, when clients branch on it.
- For Protocol Buffers: changing or [reusing a field number](https://protobuf.dev/programming-guides/proto3/). Deleted numbers and names should be reserved.

## Usually safe, with a condition

- A new optional input, if leaving it out behaves as before.
- A new output field, if consumers ignore unknown fields. Strict parsers do not.
- A new enum value in a request. In a response it can reach a client that has no case for it.
- A new endpoint or a new event type that nobody receives by default.

## Making a breaking change safely

Add the new form beside the old one, move consumers over, confirm with usage data that the old one is idle, then remove it. For events, use a new version or topic when both shapes cannot be read by the same consumer. If the interface has not been released yet, none of this is needed, so check the release history or the feature flag before raising it.

## What not to report

- Internal types that never leave the process.
- Version numbers or deprecation notices for something unreleased.
- Wording in the specification that changes nothing for a reader.
- Differences in generated files that match their source.

## Example

A booking service changes one response:

```diff
-  "duration": 30,
+  "duration": "PT30M",
```

Finding: the installed mobile app parses `duration` as an integer (`BookingDto.kt:14`), so its booking screen will fail for every user who has not updated. The web client in this repository was changed and its tests pass, which hides the problem.

Correction: keep `duration` as it is and add `duration_iso` beside it. Remove the old field once the oldest supported app version reads the new one. Cost: two fields to keep consistent until then.
