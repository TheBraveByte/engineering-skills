# Protobuf changes and what the checks catch

Buf groups its comparison rules into [four categories](https://buf.build/docs/breaking/rules/), from strict to lenient. Passing a stricter one implies passing the looser ones.

| Category | Protects | Choose it when |
|---|---|---|
| `FILE` (default) | Generated code, file by file | Others compile against your generated code, especially C++ or Python |
| `PACKAGE` | Generated code, package by package | The same, for languages where moving a type between files is harmless |
| `WIRE_JSON` | Binary and JSON encodings | Consumers generate their own code, and JSON is in use anywhere (Connect, a gRPC gateway, stored JSON) |
| `WIRE` | Binary encoding only | You are certain that only binary is used |

## Tested results

Each change was made to a small `shop.v1` schema and compared with `buf breaking`, version 1.70.0.

| Change | `FILE` | `PACKAGE` | `WIRE_JSON` | `WIRE` |
|---|---|---|---|---|
| Add a field with a new number | Pass | Pass | Pass | Pass |
| Add an enumeration value | Pass | Pass | Pass | Pass |
| Rename a field | Fail | Fail | Fail | Pass |
| Remove a field, nothing reserved | Fail | Fail | Fail | Fail |
| Remove a field, number and name reserved | Fail | Fail | Pass | Pass |
| `int32` to `int64` | Fail | Fail | Fail | Pass |
| `int32` to `string` | Fail | Fail | Fail | Fail |
| Plain field to `optional` | Fail | Fail | Pass | Pass |
| Singular `string` to `repeated` | Fail | Fail | Fail | Fail |
| Remove an RPC | Fail | Fail | **Pass** | **Pass** |
| Rename the package | Fail | Fail | Fail | Fail |

What to take from this:

- **`WIRE` and `WIRE_JSON` do not notice a removed RPC.** They compare messages, not services. If you use them, review service changes by hand.
- **Reserving a field is good practice but does not satisfy `FILE`.** Removing a field still breaks code that refers to it. Within a published version, deprecate it instead.
- **A pass for `int32` to `int64` is conditional.** An old reader [drops the high bits](https://protobuf.dev/programming-guides/proto3/) of a value that does not fit. Upgrade every reader before writing larger values.
- **An added enumeration value passes everywhere,** yet can stop a consumer's code from compiling if it has an exhaustive `switch`.

## Removing a field

```protobuf
message Order {
  reserved 3;
  reserved "note";

  string id = 1;
  int32 quantity = 2;
}
```

Reserve both. The number protects the binary format, and the name protects JSON and text formats against reuse.

## Commands

```bash
buf format -d                                  # show formatting differences; -w writes them
buf lint
buf breaking --against '.git#branch=main'
buf breaking --against '.git#tag=v1.8.0'       # compare with a release
buf generate                                   # then check that the diff is what you expect
```

A new major version is a new package, such as `shop.v2`, in its own directory, with `shop.v1` still served. Changing the package name inside the existing file removes version 1.
