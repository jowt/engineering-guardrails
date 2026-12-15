# TypeScript

The guide's rules expressed in TypeScript: settings, tools and idioms. The settings below are taken from a production multi-service codebase that follows this guide.

## Compiler

```jsonc
{
  "compilerOptions": {
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true,
    "noImplicitOverride": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "verbatimModuleSyntax": true,
    "module": "NodeNext",
    "moduleResolution": "NodeNext"
  }
}
```

In a monorepo, give each workspace package explicit `exports`. A `"source"` export condition (`customConditions: ["source"]`) lets the editor and typecheck read sibling packages from source. Go to definition then lands in real code rather than in `.d.ts` files, while builds still load `dist`.

## Lint (gates)

Use typescript-eslint's `strictTypeChecked` config with type information. In flat config, that is `tseslint.configs.strictTypeChecked` with `languageOptions.parserOptions.projectService: true`; in legacy eslintrc, it is `plugin:@typescript-eslint/strict-type-checked` with `parserOptions.project`. Then add these rules:

```js
'@typescript-eslint/no-explicit-any': 'error',
'@typescript-eslint/no-non-null-assertion': 'error',
'@typescript-eslint/consistent-type-assertions': ['error', { assertionStyle: 'never' }], // `as const` still allowed
'@typescript-eslint/no-floating-promises': ['error', { ignoreVoid: false }],
'@typescript-eslint/switch-exhaustiveness-check': 'error',
curly: ['error', 'multi-line'],
'max-params': ['error', 4],
'no-nested-ternary': 'error',
'max-lines-per-function': ['warn', { max: 40, skipBlankLines: true, skipComments: true }], // a sensor: warn only
```

Turn `max-lines-per-function` off for test files and test kits. A `describe` block is long by nature.

`verbatimModuleSyntax` already forces `import type` for types, so `consistent-type-imports` isn't needed alongside it.

## Format

Prettier, run from the repository root so it sees `.prettierignore`. Content Store's settings are a print width of 120, 4-space indentation, single quotes and no trailing commas. The exact values matter less than having a formatter own the layout.

## Dependency rules

Use **dependency-cruiser**. Gate these:

- no cycles;
- no unresolvable imports;
- no deep imports past a package's `exports`;
- production code never imports test kits;
- contracts and shared packages are leaves;
- declared pure files import no I/O;
Keep `tsPreCompilationDeps: true` so type-only imports count. Keep the rules as a small table per program, not one generated per folder. Then write a test that each kind of rule rejects a real forbidden edge.

**"Only `config.ts` reads `process.env`"** isn't an import, so dependency-cruiser can't see it. Check it with a small source test that searches for `process.env` outside the config files, or with an ESLint `no-restricted-properties` rule.

## Idioms

- **Results** are discriminated unions on `kind` or `status`, with `as const` tags, and `switch` statements checked for exhaustiveness. Expected outcomes are never thrown.
- **Absence** is `T | undefined` for optional values and `T | null` for "read, and none stored". Pick one meaning for each and keep it.
- **Parse at boundaries** with Zod, or a similar schema library, and infer types with `z.infer`. Parse every client response; never cast `res.json()`.
- **Classes for state:** `readonly #field`, a constructor taking one `deps` object, and private `#method` steps. Use plain `new X(deps)`, not `createX` factories that only wrap a constructor.
- **Narrow ports from concrete classes:** `type IngestionGateway = Pick<IngestionClient, 'ingest'>`.
- **Name contract rows,** and have both the client and the server reference `acceptRoute.name`, not the string `'accept'`.
- **Use a helper for optional fields,** so you don't scatter `...(x === undefined ? {} : { x })`. Under `exactOptionalPropertyTypes`, this pattern otherwise repeats everywhere.

## Tests

| Need | Tool |
|---|---|
| Runner | Vitest, or Mocha with Chai. Node's built-in `node:test` is fine for small packages. |
| Property-based | fast-check |
| Mutation | Stryker |
| HTTP pins | supertest with byte-compared snapshot files, and an OpenAPI snapshot |
| Fakes | a `testing` export from the package: in-memory stores that honour conditions, and a stepped clock |

## Sensors

- `lizard` for complexity;
- `jscpd` for duplication;
- `knip` for unused exports and files. Unused is not dead: read the report and ask before deleting;
- coverage from the test runner, read but not gated.
