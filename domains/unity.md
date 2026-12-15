# Unity games

The guide's rules applied to a Unity game in C#. Read [languages/csharp.md](../languages/csharp.md) for the language basics. This page covers what Unity changes: MonoBehaviours, the frame loop, scenes and prefabs, serialisation and the editor.

## Contents

- [What carries over, what changes](#what-carries-over-what-changes)
- [The doors in a game](#the-doors-in-a-game)
- [MonoBehaviours are shells](#monobehaviours-are-shells)
- [Assemblies are the dependency fence](#assemblies-are-the-dependency-fence)
- [Where code lives](#where-code-lives)
- [State, time and randomness](#state-time-and-randomness)
- [Events and lifecycles](#events-and-lifecycles)
- [Serialised data is a contract](#serialised-data-is-a-contract)
- [Unity's null](#unitys-null)
- [Frame-loop correctness](#frame-loop-correctness)
- [Tests](#tests)
- [Tooling](#tooling)
- [Worked example: a 400-line phase class](#worked-example-a-400-line-phase-class)

## What carries over, what changes

| The guide says | In a Unity game |
|---|---|
| **Decide purely, act thinly** | Game rules are plain C# classes and functions with no `UnityEngine` reference. MonoBehaviours gather input, call the rules, and apply the result to the scene. |
| **Every program has the same doors** | A bootstrap scene or object; config in ScriptableObjects; a composition root that builds the services; bindings from input and Unity callbacks to use cases |
| **A dependency fence in CI** | Assembly definitions (`.asmdef`). The compiler enforces them. |
| **Wire and saved names are a contract** | Serialised field names in scenes, prefabs and assets, and save files |
| **Inject the clock and randomness** | Pass `deltaTime` and a seeded `System.Random` into the rules. Never read `Time` or `UnityEngine.Random` inside them. |
| **At-least-once and races** | Frame order, coroutines, async loads, and events raised during iteration |
| **Results as unions** | `abstract record` hierarchies or enums with data, where your Unity version's C# allows (see below) |

**C# version.** Unity's compiler is C# 9, behind modern .NET; check `ProjectSettings/ProjectVersion.txt` and the Unity manual for your editor.

- **Not available:** file-scoped namespaces, `record struct` and `required`. They need C# 10 or later.
- **Available with a shim:** record classes and `init` need a one-line `IsExternalInit` declaration.
- **Results** are a small `sealed class` hierarchy, or an enum-tagged `readonly struct` where per-frame allocation matters.

## The doors in a game

| Door | In Unity |
|---|---|
| **Entry point** | A bootstrap scene, or one `GameBootstrap` MonoBehaviour that runs first. Set script execution order explicitly rather than relying on luck. |
| **Config** | ScriptableObject assets hold the tuning: speeds, timings, spawn tables. They are the only source of those numbers; no magic numbers in scripts. Validate them in `OnValidate` and again at start-up. |
| **Composition** | The bootstrap builds the long-lived services (save system, audio, the rules engines) and hands them to the objects that need them. Use serialised references, or a small container such as VContainer, if you want one. Don't use `FindObjectOfType` or singletons scattered through the code. |
| **Binding** | Input actions and Unity callbacks (`Update`, `OnTriggerEnter`, UI events) each call one use case. The callback is a door, not the place for the rule. |

## MonoBehaviours are shells

A MonoBehaviour should read as gather, decide, act:

```csharp
public sealed class CustomerSpawner : MonoBehaviour
{
    [SerializeField] private SpawnTuning tuning;
    [SerializeField] private CustomerView customerPrefab;
    [SerializeField] private Transform queueStart;

    private SpawnSchedule schedule;

    private void Awake() => schedule = new SpawnSchedule(tuning.Rules, new System.Random(tuning.Seed));

    private void Update()
    {
        var due = schedule.Advance(Time.deltaTime);

        foreach (var order in due)
            Spawn(order);
    }

    private void Spawn(CustomerOrder order)
    {
        var view = Instantiate(customerPrefab, queueStart.position, Quaternion.identity);
        view.Show(order);
    }
}
```

- **`SpawnSchedule` is plain C#.** It owns when customers arrive and what they order, and it is tested in milliseconds without a scene.
- **The MonoBehaviour owns only the Unity parts:** the serialised references, `Instantiate` and the view.
- **A MonoBehaviour that holds game rules is the main source of Unity spaghetti.** Its rules can't be tested, and they get tangled with rendering, input and timing.

## Assemblies are the dependency fence

Use assembly definitions to make the structure something the compiler enforces:

```text
Assets/Game/
  Rules/        Game.Rules.asmdef      "noEngineReferences": true   ← pure: no UnityEngine at all
  Content/      Game.Content.asmdef    ScriptableObject tuning types → references Rules
  Play/         Game.Play.asmdef       MonoBehaviours, views, input  → references Rules, Content, Saving
  Saving/       Game.Saving.asmdef     save format and I/O           → references Rules
  Bootstrap/    Game.Bootstrap.asmdef  composition                   → references everything it wires
Assets/Tests/
  EditMode/     Game.Rules.Tests.asmdef     → Rules (fast, no scene)
  PlayMode/     Game.Play.Tests.asmdef      → Play, Content
```

- **`noEngineReferences: true` on `Game.Rules`** means the rules can't touch `UnityEngine`. That enforces half of the pure-versus-effects rule. `System.IO`, `DateTime.Now` and `System.Random.Shared` are still reachable, so add an EditMode architecture test that bans them ([C#](../languages/csharp.md#architecture-gates)), and review for the rest.
- **The references go one way, with no cycles.** Unity rejects cyclic assembly references.
- **Split assemblies by feature inside these** when a feature grows its own rules (`Game.Rules.Kitchen`), not by kind of file.
- **Assemblies also speed up compilation:** a change recompiles its assembly and the assemblies that depend on it, not the whole project.

## Where code lives

- **Group by feature:** `Kitchen/`, `Customers/`, `DayCycle/`, `Shop/`. Not `Scripts/`, `Managers/`, `Controllers/`.
- **No `GameManager`, `UIManager` or `Utils`.** Name what the thing owns: `DayClock`, `OrderBoard`, `ScoreKeeper`, `HudPresenter`.
- **Views** (MonoBehaviours that display) sit beside the feature they display, and their names end in `View`.
- **Prefabs and assets mirror the feature folders,** so a reader finds the code and the prefab together.

## State, time and randomness

- **Rules receive time; they never read it.** Pass `deltaTime` (or a `Seconds` value) into `Advance(...)`. Tests then step time exactly, and pause, slow motion and replays work for free.
- **Rules receive randomness.** Use a seeded `System.Random` (or your own small generator), so a test or bug report can replay the exact run.
- **Model state as a state machine** when a thing has phases. For example, a customer is `Arriving → Waiting → Served | Left`. Use one enum or union, not `isWaiting`, `isServed` and `hasLeft` booleans that can disagree.
- **Units in names:** `patienceSeconds`, `walkSpeedUnitsPerSecond`.

## Events and lifecycles

- **Whoever subscribes, unsubscribes,** in a matched pair: `OnEnable`/`OnDisable`, or `Awake`/`OnDestroy`. A missing unsubscribe causes ghost handlers after a scene reload.
- **Prefer direct calls to events** when there is one listener that the caller knows about. Use events for one-to-many and for decoupling rules from views. Rules raise C# events or return results; views listen.
- **Don't change a collection while raising events over it.** Copy it first, or queue the changes until after the loop.
- **Coroutines and async loads have lifecycles.** Keep the handle and stop it when the owner is disabled. A coroutine that outlives its object is a race.

## Serialised data is a contract

- **Renaming a `[SerializeField]` field silently loses its value** in every scene, prefab and asset. Rename only with `[FormerlySerializedAs("oldName")]`, and keep that attribute until every asset has been re-saved.
- **Prefer `[SerializeField] private` to public fields.** The inspector sees it; other code doesn't.
- **Save files are persisted data.** Version the format and pin it with a golden test: load a save written by the previous version. Never rename a save field in place.
- **Treat ScriptableObject assets as config:** validated, typed, with units in the field names, and never mutated at runtime unless that is their declared job.

## Unity's null

`UnityEngine.Object` overrides `==`. A destroyed object compares equal to `null`, but it isn't really null.

- **`?.`, `??` and `is null` bypass Unity's check.** Never use them on `UnityEngine.Object` types; use `== null` or the implicit bool (`if (target)`).
- **In the pure rules assembly** this problem doesn't exist. That is another reason to keep the rules out of MonoBehaviours.
- **Nullable reference types** (`#nullable enable`) work in Unity. Turn them on in the rules assembly first.

## Frame-loop correctness

- **No allocations in `Update` in hot paths:** LINQ, closures, string concatenation and `new` lists all cause garbage-collection hitches. Cache, and reuse buffers. Use the Profiler to find them; don't guess.
- **Don't do work every frame** that only changes on an event. Recompute on change.
- **Physics goes in `FixedUpdate`, input in `Update`.** Rules that must be frame-rate independent take time as a parameter.
- **Order dependencies between objects** (A must update before B) are explicit: one coordinator calls both in order, or a script execution order is set. Never rely on luck.

## Tests

| Kind | Unity form | Use for |
|---|---|---|
| **Pure decision** | EditMode tests (NUnit) on `Game.Rules`. No scene; they run in milliseconds. | Spawning, scoring, recipes, state machines, economy. Most tests should be here. |
| **Simulation golden** | EditMode: a seeded run of N steps with a fixed `deltaTime`, comparing the final state or an event log to a golden | Catching behaviour drift during refactors |
| **Save-file pin** | EditMode: load a checked-in save from the previous version | Save compatibility |
| **Component** | PlayMode tests with a minimal test scene | MonoBehaviour wiring, physics triggers, prefab setup |
| **Smoke** | PlayMode: load the real scene, play scripted input for a few seconds, assert there are no errors and the key state is reached | A whole-game check before a build |

**Run them from the command line** so hooks and CI can:

```bash
Unity -batchmode -nographics -projectPath . -runTests -testPlatform EditMode -testResults results/editmode.xml
```

**Characterisation first.** In a tangled project, write a simulation golden or save-file pin around a hotspot before restructuring it ([rescuing](../workflow/rescuing-a-codebase.md#step-2-pin-behaviour)).

## Tooling

| Tool | Tier | Notes |
|---|---|---|
| **Assembly definitions** | Gate | The dependency fence; `noEngineReferences` for the rules |
| **Microsoft.Unity.Analyzers** | Gate | Unity-specific mistakes: wrong message signatures, `?.` on Unity objects, and more. Rider and Visual Studio include it. |
| **Roslyn analysers in the editor** | Gate or sensor | Add the analyser DLLs (Roslynator, Meziantou, StyleCop) to the project with the `RoslynAnalyzer` asset label, so Unity's compiler runs them. Choose versions built for the editor's Roslyn version, or they load silently and do nothing. Severities go in `.editorconfig`. They become a CI gate only when a batch-mode compile fails on them, for example with `-warnaserror+:<ids>` in `Assets/csc.rsp`. A warning in the IDE alone is not a gate. |
| **`dotnet format`** | Gate | Unity generates the `.csproj` and `.sln` files. Generate them first (from the editor or your IDE), then run `dotnet format --verify-no-changes` on the solution. |
| **Unity Test Framework** | Gate | The EditMode suite runs in the after-edit or before-stop hook; PlayMode runs in CI |
| **Code Coverage package** | Sensor | `com.unity.testtools.codecoverage`, read but not gated |
| **lizard**, **jb inspectcode** | Sensor | Complexity and inspections, for finding hotspots |
| **Profiler / Memory Profiler** | Sensor | Allocation and frame-time hotspots |

**Hooks for a Unity project.** The fast check is `dotnet format` on the changed files plus the EditMode tests, if the editor's batch mode is quick enough on your machine. Otherwise run the EditMode tests in the before-stop hook only. Unity's batch mode can't run while the editor has the project open. Run tests from the editor's Test Runner, or use a separate clone for agent runs.

## Worked example: a 400-line phase class

**Before:** a typical `MorningPhase` that grew. This excerpt is from its `Update`:

```csharp
void Update(){if(isOver)return;t-=Time.deltaTime;timerTxt.text=Mathf.CeilToInt(t).ToString();if(t<=0){isOver=true;PlayerPrefs.SetInt("score",score);PlayerPrefs.Save();endPanel.SetActive(true);return;}st+=Time.deltaTime;if(st>=(score>500?2f:3.5f)&&q.Count<maxQ){st=0;var r=recipes[UnityEngine.Random.Range(0,score>200?recipes.Length:3)];var c=Instantiate(custPrefab,qPos.position+Vector3.right*q.Count*1.5f,Quaternion.identity);c.Init(r,score>500?8f:12f);q.Add(c);}for(int i=q.Count-1;i>=0;i--){if(q[i].pat<=0){Destroy(q[i].gameObject);q.RemoveAt(i);combo=0;score=Mathf.Max(0,score-50);scoreTxt.text=score.ToString();}}}
```

**Its jobs, listed** ([step 4 of rescuing](../workflow/rescuing-a-codebase.md#step-4-find-the-owners)):

1. the morning clock;
2. spawn timing and difficulty;
3. recipe choice;
4. customer patience and leaving;
5. scoring and combos;
6. the HUD;
7. saving.

Every rule depends on `score`, and the rules are mixed with `Instantiate`, `Destroy`, `PlayerPrefs` and UI text.

**After:** the same behaviour, restructured. Everything the original did on a frame still happens, in the same order:

1. update the timer text;
2. end, or spawn;
3. remove impatient customers.

The randomness is still `UnityEngine.Random`. It is passed into the rules as a function, so the rules never reference the engine. Switching to a seeded generator would change which recipes appear, so it is a separate, behaviour-changing commit.

The rules are plain C# in `Game.Rules`, with no `UnityEngine` reference:

- **`MorningSettings`** is a plain class in `Game.Rules`. The `MorningTuning` ScriptableObject in `Game.Content` exposes it as `tuning.Rules`, so the rules never see the asset type.
- **`MorningStep`** is a `readonly struct`, so nothing allocates per frame.

```csharp
public sealed class MorningRules
{
    private readonly DayClock clock;
    private readonly SpawnSchedule spawns;
    private readonly ScoreKeeper score;

    /// <param name="randomRange">Picks an int in [min, max); the scene passes UnityEngine.Random.Range.</param>
    public MorningRules(MorningSettings settings, Func<int, int, int> randomRange)
    {
        clock = new DayClock(settings.LengthSeconds);
        score = new ScoreKeeper(settings.Scoring);
        spawns = new SpawnSchedule(settings.Spawning, settings.Difficulty, randomRange);
    }

    public int Score => score.Total;

    /// <summary>One frame of the morning: the time to show, and whether it ended or someone arrived.</summary>
    public MorningStep Advance(float deltaSeconds, int queueLength)
    {
        clock.Advance(deltaSeconds);
        if (clock.IsOver) return MorningStep.Ended(clock.SecondsLeft, score.Total);

        var arrival = spawns.Advance(deltaSeconds, score.Total, queueLength);
        return MorningStep.Running(clock.SecondsLeft, arrival);
    }

    /// <summary>Customers ran out of patience: each costs points (never below zero) and breaks the combo.</summary>
    public void CustomersLeft(int count) => score.LoseForDepartures(count);
}
```

The MonoBehaviour shell only applies the step to the scene:

```csharp
public sealed class MorningPhase : MonoBehaviour
{
    [SerializeField] private MorningTuning tuning;
    [SerializeField] private CustomerQueue queue;
    [SerializeField] private MorningHud hud;
    [SerializeField] private MorningEndPanel endPanel;

    private MorningRules rules;
    private ProgressSaver saver;

    public void Construct(ProgressSaver progressSaver) => saver = progressSaver; // called by the bootstrap

    private void Awake() => rules = new MorningRules(tuning.Rules, UnityEngine.Random.Range);

    private void Update()
    {
        var step = rules.Advance(Time.deltaTime, queue.Count);
        hud.ShowSecondsLeft(step.SecondsLeft);

        if (step.IsOver)
        {
            saver.SaveMorningScore(step.FinalScore);
            endPanel.Show();
            enabled = false;
            return;
        }

        if (step.Arrival is CustomerOrder order) queue.Admit(order);

        var departures = queue.RemoveImpatient();
        if (departures == 0) return;

        rules.CustomersLeft(departures);
        hud.ShowScore(rules.Score);
    }
}
```

**What changed:**

- **Each rule has an owner,** testable in EditMode: `DayClock`, `SpawnSchedule`, `Difficulty`, `ScoreKeeper`.
- **The magic numbers** (2 s or 3.5 s, 8 s or 12 s, 500 points) live in the `MorningTuning` asset, which the rules receive as plain `MorningSettings`.
- **Time and randomness are passed in.** A test drives the rules with a fixed `deltaTime` and a seeded function, and replays the whole morning.
- **Effects stay in the shell.** `Instantiate` and `Destroy` live in `CustomerQueue`, `PlayerPrefs` in `ProgressSaver`, and the UI in `MorningHud`.
- **The `Update` method reads as gather, decide, act,** in the original's frame order.
- **Before committing a restructure like this,** pin what the player sees: the last frame's timer, spawn timing, departure penalties and the saved score. Use a PlayMode test, or the manual check from [rescuing](../workflow/rescuing-a-codebase.md#step-2-pin-behaviour).

**Why the split came out this way.** It isn't shorter for its own sake. The split follows who owns each decision, and each new class names one.
