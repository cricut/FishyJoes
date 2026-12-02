# FishyJoes Support Matrix

What crosses the boundary, per type shape, runtime and direction, with the version it was measured on and the test that shows it.
This is the long form of [cans-and-cannots.md](cans-and-cannots.md).

- **L to H**: the library (Swift) hands a value to the host, or calls a host closure/protocol.
- **H to L**: the host hands a value to the library.
- Versions are FishyJoes tags. `main` was the same code as 8.6.1 when this was written.
- :white_check_mark: works, :x: does not, :warning: works with a catch.
- "Unverified" means nobody has measured it.
- "by hand" means someone ran it on that version, but no test in this repo reproduces it.

## Type shapes

| Shape | Direction | WASM / TypeScript | Kotlin (JVM) | Dart | C# |
|---|---|---|---|---|---|
| Closed enum, no payload | L to H | :white_check_mark: `Enums` tests (CI) | :white_check_mark: `EnumTests.kt` (CI, not run here) | :white_check_mark: `enum_test.dart` (CI) | :white_check_mark: `EnumTests` (CI) |
| Closed enum, no payload | H to L, a case Swift has | :white_check_mark: 8.5.0 and 8.6.1 by hand, `ClosedEnums.test.ts` (CI) | :white_check_mark: 8.5.0 and 8.6.1 by hand, `ClosedEnumsTests.kt` (CI, not run here) | :white_check_mark: 8.5.0 and 8.6.1 by hand, `closed_enum_test.dart` (CI) | :white_check_mark: 8.5.0 and 8.6.1 by hand, `ClosedEnumTests.cs` (CI) |
| Closed enum, no payload | H to L, a case Swift does not have | :x: `fatalError` -> `RuntimeError: unreachable`, catchable, instance survives (8.5.0, 8.6.1) | :warning: throws `java.lang.Error` (not an `Exception`), next call works (8.5.0, 8.6.1) | :x: process abort, exit 134, not catchable (8.5.0, 8.6.1) | :x: `fatalError`, no exception, process stuck (8.5.0, 8.6.1) |
| Closed enum, host closure returns an unknown case | H to L | :x: uncaught `RuntimeError`, process exits 1 (8.5.0, 8.6.1) | :warning: closure counts as thrown (`JNIError`), next call works (8.5.0, 8.6.1) | :x: abort, exit 134 (8.5.0, 8.6.1) | :x: `fatalError`, process stuck (8.5.0, 8.6.1) |
| Enum with payload | L to H | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 |
| Enum with payload | H to L, a known case | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 |
| Enum with payload | H to L, an unknown case | Unverified (same translator as the payload-free case) | Unverified | Unverified | Unverified |
| Struct wrapping one `String` | both | :white_check_mark: 8.5.0 :warning: TypeScript is structural, so a wrapper of another name is accepted | :white_check_mark: 8.5.0, nominal | :white_check_mark: 8.5.0, nominal | :white_check_mark: 8.5.0, nominal (compile-time check Unverified) |
| Host closure called by Swift, `async throws` | L to H | :white_check_mark: 8.5.0, 8.6.1 | :white_check_mark: 8.5.0, 8.6.1 | :white_check_mark: 8.5.0, 8.6.1 | :white_check_mark: 8.5.0, 8.6.1 |
| Host closure that is not `throws` | L to H | :x: generated code does not compile (8.5.0) | Unverified | Unverified | Unverified |
| Host-implemented protocol, sync methods | L to H | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 | :white_check_mark: 8.5.0 |
| Host-implemented protocol, `async` method | L to H | :x: witness is sync, a returned `Promise` is not awaited, process dies (8.5.0) | :x: JVM `SIGSEGV` (8.5.0) | :x: abort, "native callback outside an isolate" (8.5.0) | :x: `InvalidCastException` in the library, no crash (8.5.0) |
| Host-implemented protocol as a struct of async closures | L to H | :white_check_mark: `TestAsyncForeignSideFunctionsStruct`, `Protocols.test.ts` (CI) | Unverified | :white_check_mark: `protocols_test.dart` (CI) | Unverified |
| Host throws inside a protocol method | L to H | :x: process dies (8.5.0) | Unverified | Unverified | Unverified |

How the numbers were measured:
- Unknown-case rows: the host bindings were generated from a `Mode` with an extra case `c`, and run over a native library built from `Mode` with only `a` and `b`. That is the version-skew case, and needs no cast. For TypeScript the extra case type-checks with no `as any`.
- A correctly typed host built from the same sources as the library cannot send an unknown case on Kotlin (`sealed class`), Dart (`sealed class`) or C# (`record` with a private constructor). On TypeScript, `tsc --strict` rejects it (`Mode = "a" | "b"`) unless the caller casts. `ClosedEnums.test.ts` pins that with `@ts-expect-error`.
- The `fatalError` calls are in `TranslatedEnum.swift` (Node: line 122 for the payload-free case, line 219 for the payload path) and `TranslatedEnum+iota.swift` (Dart and C#), and are the same on 8.5.0 and 8.6.1. Only the payload-free case was run.
- Tests marked (CI) run in `integration-tests.yaml`. The valid-value tests only pin the known-case path. Every :x: and the unknown-case rows were run by hand (no test): a test can't send an unknown case without a second, newer set of bindings.
- Unverified on all rows: the native Node addon (non-WASM) behavior for an unknown case. CI's `--nodejs` run uses it. It is probably an abort there, not a catchable error.

## What to do about it

- Do not rely on a host never being newer than the library. Keep host and library on one version, or send values across as a `String` and parse them in Swift.
- Do not write `async` protocol requirements the host implements. Pass `() async throws -> T` closures, or a Swift struct of async closures.
- Closures must be `throws` (seen by hand on 8.5.0 for WASM; other targets Unverified), and protocol parameters were spelled without `any` because `any P` stopped the generator on 8.5.0 (by hand, no test).
