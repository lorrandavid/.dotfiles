---
name: angular-domain-structure
description: "Domain-first folder and file structure for Angular apps, in three layers: core/ for app-wide infrastructure, features/ for business domains, and shared/ for owner-neutral building blocks. Code in features/ and shared/ goes in narrow folders of four types (feat, ui, data-access, util), named in Nx style (feat-<name>/, ui-<name>/) in an Nx workspace and in Angular style (<name>/, ui/<name>/) otherwise. USE WHEN creating any new resource (page, component, service, store, guard, resolver, interceptor, pipe, directive, util, layout), deciding where a file belongs, wiring routes or nested URLs, importing across folders, or asked 'where do I put X?' / 'how should this be structured?'."
---

# Angular domain structure

Organize code by **business domain first**, and by **purpose type second**. Each type folder is narrow: it holds one page, one widget, one resource's data access, or one set of pure helpers.

Respect existing local instructions and approved architecture decisions. In a codebase that does not follow this structure yet, put **new** files by these rules in the nearest matching place. Do not move unrelated files unless the user asks.

## Naming style

Before you create a folder, find the naming style of the workspace:

- **Nx style**: the workspace is an Nx workspace. An `nx.json` file at the workspace root identifies an Nx workspace.
- **Angular style**: all other workspaces.

The two styles use the same four types and the same rules. Only the folder names are different:

| Type | Nx style | Angular style |
|---|---|---|
| feat | `feat-<purpose>/` | `<purpose>/` |
| ui | `ui-<purpose>/` | `ui/<purpose>/` |
| data-access | `data-access-<purpose>/` | `data-access/<purpose>/` |
| util | `util-<purpose>/` | `util/<purpose>/` |

- `<purpose>` names the one thing that the folder does, in kebab-case. Examples: `contact-edit`, `contact-card`, `customer`, `currency`.
- In Nx style, every type folder has a prefix, and all type folders sit side by side.
- In Angular style, a feat folder has no prefix, as with the folders that `ng generate` creates. `ui/`, `data-access/` and `util/` are group folders: each one holds one folder for each purpose. Do not give a feat folder one of these three names.

The rest of this skill refers to a folder by its type, for example "a feat folder" or "a ui folder". The same folder in each style:

| Folder | Nx style | Angular style |
|---|---|---|
| The contact edit page | `features/customers/feat-contact-edit/` | `features/customers/contact-edit/` |
| The contact card widget | `features/customers/ui-contact-card/` | `features/customers/ui/contact-card/` |
| The customer store and API | `features/customers/data-access-customer/` | `features/customers/data-access/customer/` |
| The currency helpers | `shared/util-currency/` | `shared/util/currency/` |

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
- `core/` does not use type folders, in either naming style.
- `app.config.ts` registers core providers. When core code needs configuration, give it a `provide<Purpose>()` function, and call that function from `app.config.ts`.

## features/ and shared/

```
Nx style                                   Angular style
features/<domain>/feat-<purpose>/<file>    features/<domain>/<purpose>/<file>
features/<domain>/<type>-<purpose>/<file>  features/<domain>/<type>/<purpose>/<file>
shared/<type>-<purpose>/<file>             shared/<type>/<purpose>/<file>
```

In this block, `<type>` is `ui`, `data-access` or `util`. `shared/` can contain all four types, but a page always belongs to a domain, so a feat folder in `shared/` is rare.

- The only file allowed directly in a domain folder is `routes.ts`.
- Do not put a type folder in another type folder, such as `feat-contact/feat-contact-edit/` or `contact-edit/ui/`. The Angular-style group folders (`ui/`, `data-access/`, `util/`) are the only exception.

| Type | Contains | Must not contain |
|---|---|---|
| feat | One page or one user flow: the routed component, its routes, and the guards that only this page uses | Reusable widgets, HTTP calls |
| ui | Presentational components, directives and pipes. They get data through inputs and report actions through outputs. | Services from data-access folders or `core/`, route definitions, HTTP, analytics calls |
| data-access | HTTP clients, stores and state, adapters to `core/` services (such as a domain analytics adapter), and resolvers that fetch data | Components |
| util | Pure TypeScript: types, interfaces, enums, constants and pure functions | Angular DI, HTTP, components |

Two domains using the same code does **not** make the code shared. If the `customers` domain owns the behavior, the code stays in `features/customers/`, even when `billing` also needs it. In that case, stop and ask the user (see [Cross-domain needs](#cross-domain-needs)).

Types and interfaces that ui components need go in a util folder, because ui folders cannot import data-access folders.

## Inside a type folder

- A type folder has **one purpose**. A feat folder holds one page or one flow. A ui folder holds one widget, or one small family of widgets that are always used together.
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
| feat | ui, data-access, util, `core/` |
| ui | ui, util |
| data-access | data-access, util, `core/` |
| util | util |

More rules:

- A feat folder does not import another feat folder. Pages connect only through routes. See [routing](references/routing.md).
- A domain does not import another domain. The only exception is a lazy route mount in a domain's `routes.ts`. See [Cross-domain needs](#cross-domain-needs).

No lint rule enforces these rules yet. Check them yourself before you finish: read the imports of every file that you created or changed.

## Decision checklist: where does X go?

1. Can a URL reach X? Then X is a page. Go to step 3.
2. Does X have no business owner? Use [core/ or shared/?](#core-or-shared) to choose between them.
3. Which business domain owns X? Put it in `features/<domain>/`. If no domain fits, ask the user before you create a new one.
4. Pick the type from the table above. Pick a `<purpose>` name that tells what the folder does.
5. Name the folder in the workspace's [naming style](#naming-style).
6. If a matching type folder already exists and X has the same purpose, add X there. If not, create a new type folder.
7. If X needs code from another domain, stop. See [Cross-domain needs](#cross-domain-needs).

## Cross-domain needs

When one domain needs another domain's behavior, choose one of these options:

- **The need is a page or a flow.** Mount the other domain's routes from this domain's `routes.ts` with lazy `loadChildren`. This is the only allowed link between domains. See [routing](references/routing.md).
- **The code has no real business owner.** Move it to `shared/` or `core/`. Use [core/ or shared/?](#core-or-shared) to choose.
- **Neither option fits.** Stop and ask the user. Show the import, the consumers and the options. Add a direct dependency only after the user approves it.

## Routes and nested URLs

Deep URLs do not create deep folders. Each page is one feat folder, and the route tree connects the pages. Read [routing](references/routing.md) before you add or change a route.

## References

- [examples.md](references/examples.md): a complete example tree in both naming styles, and correct and incorrect placements.
- [routing.md](references/routing.md): `routes.ts`, nested URLs, layouts with child routes, and routes mounted from other domains.
