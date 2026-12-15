# Scala

The guide's rules expressed in Scala: settings, tools and idioms. These assume Scala 3; Scala 2.13 equivalents are noted.

## Compiler (gates)

- **sbt-tpolecat** sets a strict flag set per Scala version. Use its CI mode so warnings fail the build.
- If you set flags by hand: `-Werror`, `-Wunused:all`, `-Wvalue-discard`, `-deprecation` and `-feature`. In Scala 3, add `-Yexplicit-nulls` where the codebase can take it, and `-language:strictEquality` with `derives CanEqual` for domain types. In 2.13, use `-Xfatal-warnings` and `-Xlint`.

## Format and lint

- **scalafmt** owns the layout. Gate it with `scalafmtCheckAll`.
- **scalafix** gates rules with one right answer: `OrganizeImports`, `RemoveUnused`, and `DisableSyntax` for `null`, `var`, `return`, `throw` in pure code, and `asInstanceOf`. Semantic rules such as `RemoveUnused` and `OrganizeImports` need SemanticDB (`semanticdbEnabled := true`) and the compiler's unused warnings on. Gate with `scalafixAll --check`.
- **WartRemover** gates: `Any`, `AsInstanceOf`, `Null`, `OptionPartial` (`.get`), `TryPartial`, `IterableOps` (`.head` on possibly-empty collections) and `Return`. Wart names and Scala 3 support vary by version, so check the list against the version you install.

**One check command,** as an sbt alias:

```scala
addCommandAlias("check", "scalafmtCheckAll; scalafmtSbtCheck; scalafixAll --check; test")
```

## Architecture

- **sbt subprojects** are the main dependency fence. Each one's `dependsOn` is the declared edge, and sbt rejects cycles. Put contracts and pure decisions in their own subprojects, with no effect libraries on their classpath.
- **ArchUnit** works on compiled Scala classes for package-level rules, with some noise from synthetic classes.
- **sbt-explicit-dependencies** reports undeclared and unused library dependencies.

## Idioms

- **Results** are an `enum`, or a `sealed trait` with case classes, matched exhaustively. Use `Either[Refusal, Applied]` for two-way outcomes. Don't throw for expected outcomes.
- **Absence:** `Option`. Never call `.get`; pattern-match or `fold`. Let no `null` in from Java APIs without `Option(...)`.
- **Units and identity:** use `opaque type OrderId = String` with a smart constructor, and `FiniteDuration` for time.
- **Pure decisions, effects at the edge.** If the codebase uses an effect system (cats-effect `IO`, ZIO), keep the decisions as plain functions outside it, and run the effects in a thin shell. Don't use `IO` for a calculation.
- **Visual weight:** for-comprehensions over long `flatMap` chains. Name intermediate values. Avoid point-free style and operator soup a newcomer can't read. Readability beats cleverness.
- **Implicits and givens are for type classes and context,** never for hiding ordinary dependencies. A dependency the reader needs to know about is passed explicitly, or held by a class constructor.
- **Classes for state:** a `final class` with constructor dependencies, and `private` steps.

## Tests

| Need | Tool |
|---|---|
| Runner | munit or ScalaTest; weaver or munit-cats-effect for `IO` code |
| Property-based | ScalaCheck, or munit-scalacheck |
| Mutation | stryker4s |
| Clock | Pass a clock; with cats-effect, `TestControl` steps time deterministically |

## Sensors

`lizard`, scoverage (read, not gated), PMD CPD or jscpd for duplication, and scalafix's unused-code reports.
