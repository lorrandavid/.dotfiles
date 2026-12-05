---
name: angular-domain-structure
description: "Domain-first folder and file structure for Angular apps, in three layers: core/ for app-wide infrastructure, features/ for business domains with narrow type folders (feat-, ui-, data-access-, util-), and shared/ for owner-neutral building blocks. USE WHEN creating any new resource (page, component, service, store, guard, resolver, interceptor, pipe, directive, util, layout), deciding where a file belongs, wiring routes or nested URLs, importing across folders, or asked 'where do I put X?' / 'how should this be structured?'."
---

# Angular domain structure

Organize code by **business domain first**, and by **purpose type second**. Each type folder is narrow: it holds one page, one widget, one resource's data access, or one set of pure helpers.

Respect existing local instructions and approved architecture decisions. In a codebase that does not follow this structure yet, put **new** files by these rules in the nearest matching place. Do not move unrelated files unless the user asks.

## Layers

The app has three layers. Each layer is a folder directly in `src/app/`:

| Layer | Contains |
|---|---|
| `core/` | App-wide infrastructure: code that the app root sets up once, at bootstrap or in `app.{ts,html}`. Examples: HTTP interceptors, app initializers, the global error handler, the base and root layouts, and app-wide singleton services that this setup needs. Nothing that a URL can reach. |
| `features/` | One folder for each business domain, such as `features/customers/` or `features/billing/`. A domain holds all the code that it owns: its pages, widgets, state, API access and rules. |
| `shared/` | Reusable building blocks with no business owner and no app-level setup, that two or more domains need: design-system widgets, generic pipes and directives, pure helpers. |

The only files allowed directly in `src/app/` are the app root files: `app.ts`, `app.html`, the app styles, `app.config.ts` and `app.routes.ts`.

Do not create other layers, such as `pages/`, `components/` or `services/`.

### core/ or shared/?

Both hold code with no business owner. To choose, ask these questions in order:

1. Can a URL reach it? Then it is a page. It goes in `features/`, never in `core/` or `shared/`.
2. Does the app root set it up once, for example with a provider, an initializer or a script in `app.config.ts`, and does the whole app use the same single instance? Put it in `core/`.
3. Does `core/` code need it? Put it in `core/`, because `core/` cannot import `shared/`. For example, an auth service that an HTTP interceptor uses goes in `core/`.
4. Otherwise, put it in `shared/`.

Features can call `core/` services at runtime. Calls from features do not make the code `shared/`.

## core/

```
core/<purpose>/<file>
```

- Each folder has one purpose, such as `core/http/`, `core/layout/` or `core/error-handling/`.
- Files sit flat in the purpose folder.
- `app.config.ts` registers core providers. When core code needs configuration, give it a `provide<Purpose>()` function, and call that function from `app.config.ts`.

## features/ and shared/

```
features/<domain>/<type>-<purpose>/<file>
shared/<type>-<purpose>/<file>
```

- `<type>` is one of `feat`, `ui`, `data-access` or `util`.
- `<purpose>` names the one thing that the folder does, in kebab-case. Examples: `feat-contact-edit`, `ui-contact-card`, `data-access-customer`, `util-currency`.
- The only file allowed directly in a domain folder is `routes.ts`.
- Do not nest type folders, such as `feat-contact/feat-contact-edit/`.

| Type | Contains | Must not contain |
|---|---|---|
| `feat-` | One page or one user flow: the routed component, its routes, and the guards that only this page uses | Reusable widgets, HTTP calls |
| `ui-` | Presentational components, directives and pipes. They get data through inputs and report actions through outputs. | Services from `data-access-` or `core/`, route definitions, HTTP, analytics calls |
| `data-access-` | HTTP clients, stores and state, adapters to `core/` services (such as a domain analytics adapter), and resolvers that fetch data | Components |
| `util-` | Pure TypeScript: types, interfaces, enums, constants and pure functions | Angular DI, HTTP, components |

Two domains using the same code does **not** make the code shared. If the `customers` domain owns the behavior, the code stays in `features/customers/`, even when `billing` also needs it. In that case, stop and ask the user (see [Cross-domain needs](#cross-domain-needs)).

Types and interfaces that `ui-` components need go in a `util-` folder, because `ui-` cannot import `data-access-`.

## Inside a type folder

- A type folder has **one purpose**. A `feat-` folder holds one page or one flow. A `ui-` folder holds one widget, or one small family of widgets that are always used together.
- Keep the main entity's files together and flat: the component class, template, styles, spec, and private helpers that only it uses.
- When a folder starts to hold a second unrelated purpose, split it into a new type folder. Do not add sub-folders to hide the mix.
- Put one class in each file.
- Name files with kebab-case. Follow the project's file-suffix convention. If the project has none, follow the official Angular style guide.

## Dependency rules

Every import must pass **both** tables.

Layer rules:

| From | May import |
|---|---|
| `core/` | `core/` only |
| `features/<domain>/` | the same domain, `shared/`, `core/` |
| `shared/` | `shared/`, `core/` |
| `app.config.ts`, `app.routes.ts`, domain `routes.ts` | anything they need to compose the app or the domain |

Type rules, in `features/` and `shared/`:

| From | May import |
|---|---|
| `feat-` | `ui-`, `data-access-`, `util-`, `core/` |
| `ui-` | `ui-`, `util-` |
| `data-access-` | `data-access-`, `util-`, `core/` |
| `util-` | `util-` |

More rules:

- `feat-` folders do not import other `feat-` folders. Pages connect only through routes. See [routing](references/routing.md).
- A domain does not import another domain. The only exception is a lazy route mount in a domain's `routes.ts`. See [Cross-domain needs](#cross-domain-needs).

No lint rule enforces these rules yet. Check them yourself before you finish: read the imports of every file that you created or changed.

## Decision checklist: where does X go?

1. Can a URL reach X? Then X is a page. Go to step 3.
2. Does X have no business owner? Use [core/ or shared/?](#core-or-shared) to choose between them.
3. Which business domain owns X? Put it in `features/<domain>/`. If no domain fits, ask the user before you create a new one.
4. Pick the type from the table above. Pick a `<purpose>` name that tells what the folder does.
5. If a matching type folder already exists and X has the same purpose, add X there. If not, create a new type folder.
6. If X needs code from another domain, stop. See [Cross-domain needs](#cross-domain-needs).

## Cross-domain needs

When one domain needs another domain's behavior, choose one of these options:

- **The need is a page or a flow.** Mount the other domain's routes from this domain's `routes.ts` with lazy `loadChildren`. This is the only allowed link between domains. See [routing](references/routing.md).
- **The code has no real business owner.** Move it to `shared/` or `core/`. Use [core/ or shared/?](#core-or-shared) to choose.
- **Neither option fits.** Stop and ask the user. Show the import, the consumers and the options. Add a direct dependency only after the user approves it.

## Routes and nested URLs

Deep URLs do not create deep folders. Each page is one `feat-` folder, and the route tree connects the pages. Read [routing](references/routing.md) before you add or change a route.

## References

- [examples.md](references/examples.md): a complete example tree, and correct and incorrect placements.
- [routing.md](references/routing.md): `routes.ts`, nested URLs, layouts with child routes, and routes mounted from other domains.
