---
name: api-contract-changes
description: "Change a contract that other programs depend on without breaking them: REST or OpenAPI, protobuf and gRPC, and events or messages. Classify each change as compatible or breaking for every consumer, run automated comparison, evolve additively, and deprecate and remove on evidence. Use when adding, renaming, retyping or removing a field, endpoint, enum value, error, RPC, topic or event, when editing a .proto or OpenAPI file, or when reviewing such a change."
---

# API contract changes

A contract is everything a consumer can come to rely on, not only what the schema file says. That includes field names, defaults, ordering, error codes, timing and which values may be empty. You control when your side changes. You rarely control when the other side does, so every change has to work with consumers that have not been updated.

**Not for:** functions inside one deployable unit, where the compiler finds every caller and all of them change together.

## Inputs

- The contract file, and the generated files or documentation derived from it.
- Who consumes it: your own services, partners, mobile applications that users may never update, stored messages.
- Which encodings are used. Protobuf sent as JSON has different rules from protobuf sent as binary.
- The previous released version to compare with, not only the main branch.

## 1. Work out the direction

A change is safe or not depending on who writes the data and who reads it.

| | Data sent **to** you (requests, commands) | Data you send **out** (responses, events) |
|---|---|---|
| Add an optional field | Safe | Safe if consumers ignore unknown fields |
| Add a required field | **Breaking**: old senders omit it | Safe |
| Remove a field | Breaking if you reject unknown fields. Otherwise its meaning is silently lost | **Breaking** |
| Optional becomes required | **Breaking** | Safe |
| Required becomes optional | Safe | **Breaking**: readers assume it is there |
| Accept more values | Safe | **Breaking** for readers that list every case |
| Accept fewer values | **Breaking** | Safe |

Remember it as: accept more, promise no less.

An event is outgoing data with an extra difficulty. Old messages stay in the queue or log, so new readers must understand old messages **and** old readers must understand new ones.

## 2. Look for breaks that no tool reports

- The same field with a new meaning, unit or format. "Price" changing from net to gross passes every schema check and corrupts every invoice.
- A changed default, page size or sort order.
- A new error code where consumers branch on the old one, or an error becoming a success with an empty body.
- Tighter validation or a lower rate limit.
- A response that becomes slower than the timeouts consumers have set.

Google's compatibility guidance treats [visible behaviour as part of the contract](https://google.aip.dev/180) for this reason. Search for real uses of the field in consumers rather than asking only whether the documentation promised it.

## 3. Choose the least disruptive route

1. **Add beside.** Add a new field or endpoint and keep the old one working and filled in. Most changes can be done this way.
2. **Expand and contract.** Add the new, move consumers over, remove the old after measuring that nobody uses it.
3. **New version.** Use this when the model itself changes. It costs two implementations, two sets of documentation and a migration, for as long as the slowest consumer takes. A new version does not remove the need to support the old one.

If every consumer deploys together with you, option 2 can be quick. Confirm that this is true: a rolling deployment alone means that both versions run at once.

## 4. Make the change

### REST and OpenAPI

- **Keep method semantics.** `GET` stays free of side effects, and `PUT` and `DELETE` stay [idempotent](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.2), because clients and intermediaries may retry them.
- **Status codes.** Clients must treat an unknown code [as the general code of its class](https://www.rfc-editor.org/rfc/rfc9110.html#section-15), so 422 in place of 400 is tolerable in theory. Many clients compare exact numbers, so check.
- **Errors.** Use a stable machine-readable `type`, for example with [problem details](https://www.rfc-editor.org/rfc/rfc9457.html). Consumers should not parse the human-readable `detail`, which leaves you free to improve it.
- **Unknown fields.** JSON Schema [allows additional properties by default](https://json-schema.org/understanding-json-schema/reference/object). Setting `additionalProperties: false` on responses makes every later addition a break for consumers that validate.
- **Enumerations in responses.** Document from the first release that new values may appear and what to do with an unknown one.

### Protobuf and gRPC

- Never change a field's number or reuse a removed one. When you remove a field, [reserve its number and its name](https://protobuf.dev/programming-guides/proto3/).
- Start each enumeration with a zero value named `..._UNSPECIFIED`.
- If the messages are ever sent as JSON, [field names are part of the wire format](https://protobuf.dev/programming-guides/json/), so a rename breaks consumers.
- Some type changes, such as `int32` to `int64`, are readable but can lose data in old readers. Treat them as breaking unless you control every reader.

[references/protobuf.md](references/protobuf.md) lists which changes each Buf category catches, with tested results.

### Events and messages

- Give each event a unique identifier, so that consumers can discard duplicates. [CloudEvents](https://github.com/cloudevents/spec/blob/v1.0.2/cloudevents/spec.md) defines `source` plus `id` for this.
- Describe a fact in the past tense, such as `order.paid`. Do not change what a published event means. Publish a new type instead.
- For a breaking change, publish both types for a while, and make sure no consumer acts on both.
- Test new readers with stored examples of every old version you may still have to replay.

## 5. Compare automatically

Run the comparison against the released contract, in continuous integration:

```bash
# Protobuf
buf lint
buf breaking --against '.git#tag=v1.8.0'   # your last release; fetch tags first in CI

# OpenAPI, for example with oasdiff
oasdiff breaking --fail-on ERR released/openapi.yaml openapi.yaml
```

[`buf breaking`](https://buf.build/docs/breaking/) uses the `FILE` category unless configured otherwise. [`oasdiff`](https://github.com/oasdiff/oasdiff/blob/main/docs/BREAKING-CHANGES.md) separates definite breaks (`ERR`) from possible ones (`WARN`), so read the warnings too.

Then:

- Regenerate clients, servers and documentation with the project's command. Never edit generated files by hand. Confirm that a second run changes nothing.
- Read the generated difference as a consumer would. An added enumeration value may stop their code compiling.
- Replay recorded requests and messages from the previous version against the new code.

A passing tool means that no structural break was found. It does not cover section 2.

## 6. Deprecate and remove on evidence

1. Mark it in the contract (`deprecated: true` in OpenAPI, `[deprecated = true]` in protobuf), name the replacement and give a date.
2. Announce it at runtime too. HTTP has a [`Deprecation`](https://www.rfc-editor.org/rfc/rfc9745.html) header and a [`Sunset`](https://www.rfc-editor.org/rfc/rfc8594.html) header. The date formats differ, and the sunset date must not be earlier than the deprecation date:

   ```http
   Deprecation: @1782864000
   Sunset: Thu, 31 Dec 2026 23:59:59 GMT
   Link: <https://api.shop.example/docs/orders-v2>; rel="deprecation"; type="text/html"
   ```

3. Measure use by consumer, not in total. The last 1% may be your largest partner.
4. Remove only when use has been zero for longer than the slowest consumer's cycle, such as a monthly job. If you can, fail it briefly on an announced date first, to find consumers nobody knew about.

## Worked example

An online shop returns `"total": "12.50"` and now needs several currencies.

**Poor.** Change `total` to an object:

```json
{ "id": "o_81", "total": { "amount_minor": 1250, "currency": "EUR" } }
```

Every client that reads `total` as text fails, including installed mobile versions.

**Better.** Add beside, and keep the old field truthful:

```json
{
  "id": "o_81",
  "total": "12.50",
  "total_money": { "amount_minor": 1250, "currency": "EUR" }
}
```

One behaviour question remains that no tool will raise: what should `total` contain for an order in yen? An old client will display "1250" with a euro sign. The decision is to refuse non-euro orders for clients that have not opted in, until the last consumer of `total` has moved.

## Output

A short note with the change:

- Each change, its direction, and whether it is compatible, with the reason.
- The comparison command, the version compared with, and its result.
- Regenerated files, and consumers that need to act, with an owner for each.
- For deprecations: replacement, date, and how use is measured.

Publishing to a schema registry or sending a specification to a client generator can release code to others. Do it through the normal release step, after approval.

## Common failures

- Comparing only with the main branch. Consumers run releases, so compare with the oldest one still in use as well.
- Silencing the comparison tool for a whole file to get one accepted change through. Ignore the single rule and path, with a reason.
- Making a field required because "everyone sends it". Measure first.
- Returning `null` where a field used to be absent, or the reverse. Many clients treat them differently.
