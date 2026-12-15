# C#

The guide's rules expressed in C# and .NET: settings, tools and idioms. For Unity, which constrains some of these, also read [domains/unity.md](../domains/unity.md).

## Project settings (gates)

Put these in `Directory.Build.props`, so every project gets them:

```xml
<Project>
  <PropertyGroup>
    <Nullable>enable</Nullable>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
    <!-- Size and complexity rules are sensors: they warn, and never fail the build. -->
    <WarningsNotAsErrors>S138;S3776;CA1502;CA1505</WarningsNotAsErrors>
    <AnalysisLevel>latest-recommended</AnalysisLevel>
    <EnforceCodeStyleInBuild>true</EnforceCodeStyleInBuild>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
</Project>
```

**Keep sensor rules out of the error set.** `TreatWarningsAsErrors` promotes every warning. Without `WarningsNotAsErrors`, a method-length warning becomes a build failure, and an agent will split methods until the build passes.

On a legacy codebase, start with `TreatWarningsAsErrors` off and use `WarningsAsErrors` for a named list. Then grow the list ([ratchets](../workflow/rescuing-a-codebase.md#ratchets-for-existing-code)).

## Format and style

- **`dotnet format --verify-no-changes`** is the format gate, driven by `.editorconfig`.
- In `.editorconfig`, require braces for multi-line bodies (`csharp_prefer_braces = when_multiline:warning`), so a one-line guard clause stays one line. Use file-scoped namespaces (C# 10+). Set the "use conditional expression" suggestions (`IDE0045`, `IDE0046`) to `none`. Otherwise the IDE keeps proposing ternary cascades that hurt readability.
- **Blank lines between steps** need judgement; no tool can place them for you. StyleCop.Analyzers' `SA1513` (blank line after a closing brace) and `SA1516` (blank line between members) give the code room to breathe.

## Analysers

| Package | Tier | Notes |
|---|---|---|
| .NET analysers (`AnalysisLevel`) | Gate | Built in: correctness, security and performance |
| **Roslynator.Analyzers** | Gate or sensor | Hundreds of simplifications. Enable a chosen set as warnings; leave the rest as suggestions. |
| **Meziantou.Analyzer** | Gate | Good correctness rules: async, `CancellationToken` flow, string comparison |
| **SonarAnalyzer.CSharp** | Sensor | `S3776` (cognitive complexity) and `S138` (method length) as warnings only. Never errors. |
| **StyleCop.Analyzers** | Gate, chosen rules only | Spacing and ordering. Turn off the documentation-everywhere rules. |
| **JetBrains `jb inspectcode`** | Sensor | A free command-line run of ReSharper's inspections; gives a whole-solution report |

**Set severities in `.editorconfig`** (`dotnet_diagnostic.<id>.severity = warning`), not in rulesets, so the IDE and CI agree.

## C# version

Modern .NET uses the latest C#. **Unity's compiler is C# 9,** so it has no file-scoped namespaces, record structs or `required`. Check the project before using a feature; see [Unity](../domains/unity.md#what-carries-over-what-changes).

## Architecture (gates)

- **Projects and assemblies are the main fence.** References are the declared edges, and the compiler rejects cycles. Put pure decisions and contracts in projects that reference no I/O or framework packages.
- **NetArchTest** or **ArchUnitNET** handle rules inside an assembly:

```csharp
[Fact]
public void Decisions_are_pure() =>
    Types.InAssembly(typeof(Scoring).Assembly)
        .That().ResideInNamespace("Game.Rules")
        .ShouldNot().HaveDependencyOnAny("UnityEngine", "System.IO", "System.Net", "System.Threading", "System.Diagnostics")
        .GetResult().IsSuccessful.Should().BeTrue("rules are pure; effects belong in the shells that call them");
```

**A namespace rule can't catch everything.** `DateTime.Now`, `Environment` and `Random.Shared` live in `System`. Pair the rule with a review check, or an analyser ban (`BannedApiAnalyzers` with a `BannedSymbols.txt`), for those members. **Prove the rule can fail:** add a `File.ReadAllText` call to a rules class once, and watch the test go red.

## Idioms

- **Results:** C# has no built-in discriminated unions. Use a small `abstract record` hierarchy with a `switch` expression, and add a default arm that throws an invariant error:

```csharp
public abstract record ServeOutcome
{
    public sealed record Served(int Points) : ServeOutcome;
    public sealed record WrongDish(string Expected) : ServeOutcome;
    public sealed record TooLate : ServeOutcome;
}
```

- **Absence:** turn nullable reference types on everywhere. `T?` means "may be absent". Never use `!` (null-forgiving) to quieten the compiler, except at a proven boundary with a comment.
- **Value types:** use `readonly record struct` (C# 10+), or `readonly struct` in Unity, for small values with units or identity (`Seconds`, `CustomerId`). Validate in the constructor.
- **Interfaces** keep the `I` prefix; it is the language's convention. Still, add one only for two implementations or a seam you must fake.
- **Classes for state:** `private readonly` fields, and a constructor taking the dependencies. A DI container, if any, lives in the composition root only.
- **Async:** pass a `CancellationToken` through every async path. Never use `async void`, except for event handlers. Never block on `.Result`.
- **Exceptions:** catch narrowly. Programming errors (`NullReferenceException`, `InvalidOperationException` from a broken invariant) propagate.
- **Events:** whoever subscribes must unsubscribe. Pair the two in one lifecycle method pair.

## Tests

| Need | Tool |
|---|---|
| Runner | xUnit or NUnit (Unity uses NUnit) |
| Assertions | FluentAssertions, Shouldly, or the runner's own |
| Property-based | FsCheck or CsCheck |
| Golden files | **Verify**, for snapshot testing of objects and files |
| Mutation | Stryker.NET |
| Clock | Inject `TimeProvider` (.NET 8+), with `FakeTimeProvider` in tests |

## Sensors

`lizard`, `jb inspectcode`, code metrics (`Microsoft.CodeAnalysis.Metrics`), coverage from coverlet (read, not gated), and SonarQube if it is in use.
