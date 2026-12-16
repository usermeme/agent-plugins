# TypeScript Standards

TypeScript-specific rules. Naming, exports, and organization rules from the main SKILL.md apply on top of these.

## Interfaces vs Types

- **`interface`**: shapes of objects and classes.
- **`type`**: everything else — unions, intersections, aliases, mapped/conditional types.
- No `I`/`T` prefixes anywhere, including generics. Generic parameters get descriptive `PascalCase` names: `Entity`, `Response`, `Item` — not `T`, `K`, `TResponse`.

## Arrays

- `number[]` syntax, not `Array<number>`.
- No inline object arrays (`{ id: number }[]`). Name the element shape first:

```ts
interface User {
  id: number;
}

const users: User[] = [];
```

A named element type documents intent and gets reused the moment a second consumer appears.

## Function Signatures

**Props by default.** A function takes its inputs as one props object, typed by a named interface `<FunctionName>Props` and destructured in the signature — the same shape React components already use.

- **Three or more parameters: always props.**
- **One or two: props is still recommended.** Stay positional only when the call reads clearly without names — one obvious argument (`toSlug(title)`) or a pair that can't be confused. Two values of the same type (two ids, two strings, two booleans) always go in props.
- Name the interface after the function (`createStateBucket` → `CreateStateBucketProps`), export it when callers build the object elsewhere, and keep its fields alphabetical.
- Optional inputs are optional fields with defaults in the destructuring (`{ ttl = DEFAULT_TTL }`), not trailing optional parameters.
- Don't split one meaningful object back into positional parameters: pass `stack`, not `stack.repository, stack.kind`.

Positional:

```ts
const createEmailForwards = (
  provider: Provider,
  zone: string,
  zoneId: string,
  forwards: EmailForward[]
) => { … };

createEmailForwards(provider, zone, zoneId, emailForwards);
```

Props:

```ts
interface CreateEmailForwardsProps {
  forwards: EmailForward[];
  provider: Provider;
  zone: string;
  zoneId: string;
}

const createEmailForwards = ({ forwards, provider, zone, zoneId }: CreateEmailForwardsProps) => { … };

createEmailForwards({ forwards: emailForwards, provider, zone, zoneId });
```

The call reads without opening the declaration, `zone` and `zoneId` can't be swapped silently, and a new optional input changes no call site.

### One family, one signature

Functions that do the same kind of job — factories (`create*`), builders, handlers, mappers — share one signature style. If one function of the family takes props, every one does, even one with a single input:

```ts
createDeployer({ dependencies, stack });
createStateBucket({ deployerMember, sharedApis, stack });
createInfraBotKey({ sharedApis });
```

- A **family** is the functions a reader sees side by side: the factories of one module tree, the handlers of one router, the mappers of one feature. When unsure, a shared prefix in one module tree is a family.
- When any member grows a third parameter, convert the whole family in the same PR, with the sibling conversion in its own `refactor:` commit before the feature ([refactoring](../../refactoring/SKILL.md) §3). Make the change easy, then make the easy change.
- For a published or external API, deprecate the positional form first instead of breaking consumers ([refactoring](../../refactoring/SKILL.md) §5).
- A function with no inputs stays `createWif()`: an empty props object adds nothing.

### Exceptions

Signatures that aren't yours to choose: callbacks whose shape the caller sets (`map`, `reduce`, `sort`, event handlers, middleware), constructors a DI container calls, and overrides or implementations of a library API. A published API keeps its positional form until a deprecation cycle retires it.

## Type Safety & Strictness

- **`any` is forbidden.** It silently disables checking for everything it touches. Use `unknown` for truly dynamic data — it forces narrowing before use.
- **Avoid `as` assertions.** A cast is a promise the compiler can't verify. Instead:
  - **Type guards**: `const isUser = (value: unknown): value is User => …`
  - **Validation libraries** (e.g., Zod) at trust boundaries — API responses, storage, user input.
  - If a third-party library's types force a cast, isolate it in one place with an `eslint-disable-next-line <rule> -- <technical justification>` directive (the reason lives inside the directive, not in a separate comment).
- **Inference first**: Let TypeScript infer local types. Write explicit return types for public APIs and for functions complex enough that the inferred type wouldn't be obvious to a reader.

## Modeling State & Failures

Discriminated unions are the default for states and expected failures (see Error Handling in SKILL.md):

```ts
type FetchState =
  | { status: 'idle' }
  | { status: 'loading' }
  | { status: 'success'; data: User[] }
  | { status: 'error'; error: Error };
```

The compiler then enforces that every branch is handled — impossible states become unrepresentable.

## Immutability

- Use `readonly` properties and `ReadonlyArray` for constants and stable data structures that must not be mutated. Not required on every property — apply it where mutation would be a bug.
- Prefer `as const` for literal constant objects/tuples.
