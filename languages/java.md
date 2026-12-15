# Java

The guide's rules expressed in Java: settings, tools and idioms. These assume Java 21 or later.

## Compiler and nullness (gates)

- Compile with **`-Xlint:all -Werror`**.
- Use **Error Prone** with **NullAway**, and annotate packages `@NullMarked` (JSpecify). Unannotated references are then non-null, so `null` must be declared with `@Nullable`. Tell NullAway its scope: `-XepOpt:NullAway:OnlyNullMarked=true`, or `-XepOpt:NullAway:AnnotatedPackages=com.example`.
- Fail the build on warnings. Suppressions need a comment saying why.

## Format and lint

- **Spotless** with google-java-format or palantir-java-format owns the layout. Gate it with `spotlessCheck`.
- **Checkstyle** for the few rules with one right answer: no star imports, braces required, `ParameterNumber` at a maximum of 4 or 5. Set `MethodLength` and `CyclomaticComplexity` to `warning` only (sensors).
- **PMD** for real bug patterns. Its CPD tool reports duplication as a sensor.
- **SpotBugs** for the bug patterns Error Prone misses.

## Architecture (gates)

**ArchUnit** tests express the dependency rules as code:

```java
@ArchTest
static final ArchRule decisionsArePure = classes()
    .that().resideInAPackage("..accept.plan..")
    .should().onlyDependOnClassesThat()
    .resideInAnyPackage("..accept.plan..", "..contracts..", "java.lang..", "java.util..", "java.time..")
    .because("accept plans are pure decisions; I/O belongs in the Acceptance shell");

@ArchTest
static final ArchRule noCycles = slices().matching("com.example.(*)..").should().beFreeOfCycles();
```

The `.because(...)` text is the message the fixer sees, so make it say what to do.

**Keep the allowlist narrow,** and **prove the rule can fail.** Don't allow `java..` wholesale, or the shell package: either one lets `java.nio.file.Files` or the I/O shell in. Add a `Files.readString` call to a plan class once, and watch the test go red. `java.time` admits `Clock.systemUTC()`; review for it, or ban it with Error Prone or Checkstyle. Use Java modules (JPMS), or Gradle modules, to make package entry points explicit.

## Idioms

- **Results** are `sealed interface` types with `record` cases, matched with an exhaustive `switch`. The compiler rejects a missing case:

```java
sealed interface AcceptOutcome permits Applied, Stale, Contended {}
record Applied(int revision) implements AcceptOutcome {}
record Stale() implements AcceptOutcome {}
record Contended() implements AcceptOutcome {}
```

- **Absence:** use `Optional<T>` for return values only. Never use it for fields or parameters; use `@Nullable` there. Never return `null` for a collection; return it empty only if empty is a real answer.
- **Value types are `record`s,** with validation in the compact constructor. Wrap primitives that carry units or identity: `Duration`, `OrderId`, not `long`.
- **Classes for state:** `final` fields, one constructor taking the dependencies, and no field injection. With a DI container, keep it in the composition root; business classes don't know it exists.
- **Checked exceptions:** use them for recoverable operational failures at boundaries, or convert to a result. Never `catch (Exception e)` without rethrowing programming errors.
- **Avoid Lombok's `@Data` and `@Builder` on domain types.** Records cover most of it, visibly.

## Tests

| Need | Tool |
|---|---|
| Runner and assertions | JUnit 5 and AssertJ |
| Property-based | jqwik |
| Mutation | PIT (pitest), on decision packages |
| Real dependencies | Testcontainers, where a fake can't be faithful |
| Golden and approval files | ApprovalTests, or a small byte-compare helper |
| Clock | Inject `java.time.Clock`, with `Clock.fixed` or a stepped test clock |

## Sensors

PMD CPD, `lizard`, JaCoCo coverage (read, not gated), and SonarQube if it is in use. Mutation scores come from PIT.
