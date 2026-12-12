---
name: angular-domain-structure
description: "Domain-first folder and file structure for Angular CLI workspaces, in three layers: core/ for app-wide infrastructure, features/ for business domains, and shared/ for owner-neutral building blocks. Code in features/ and shared/ goes in narrow folders of four types: feature (<name>/), ui (ui/<name>/), data-access (data-access/<name>/) and util (util/<name>/). Do not use in an Nx workspace (a workspace with nx.json at its root). USE WHEN creating any new resource (page, component, service, store, guard, resolver, interceptor, pipe, directive, util, layout), deciding where a file belongs, wiring routes or nested URLs, importing across folders, or asked 'where do I put X?' / 'how should this be structured?'."
---

# Angular domain structure

Organize code by **business domain first**, and by **purpose type second**. Each type folder is narrow: it holds one page, one widget, one resource's data access, or one set of pure helpers.

**Do not use this skill in an Nx workspace.** If an `nx.json` file is at the workspace root, ignore this skill, and follow the Nx conventions of the workspace.

Respect existing local instructions and approved architecture decisions. In a codebase that does not follow this structure yet, put **new** files by these rules in the nearest matching place. Do not move unrelated files unless the user asks.

## Type folders

Code in `features/` and `shared/` goes in folders of four types:

| Type | Folder | Example |
|---|---|---|
| feature | `<purpose>/` | `features/customers/contact-edit/` |
| ui | `ui/<purpose>/` | `features/customers/ui/contact-card/` |
| data-access | `data-access/<purpose>/` | `features/customers/data-access/customer/` |
| util | `util/<purpose>/` | `shared/util/currency/` |

- `<purpose>` names the one thing that the folder does, in kebab-case. Examples: `contact-edit`, `contact-card`, `customer`, `currency`.
- A feature folder has no prefix, as with the folders that `ng generate` creates.
- `ui/`, `data-access/` and `util/` are group folders: each one holds one folder for each purpose. Do not give a feature folder one of these three names.

## Layers

The app has three layers. Each layer is a folder directly in `src/app/`:

| Layer | Contains |
|---|---|
| `core/` | App-wide infrastructure: code that the app root sets up once, at bootstrap or in `app.{ts,html}`. Examples: HTTP interceptors, app initializers, the global error handler, the base and root layouts, and app-wide singleton services that this setup needs. Nothing that a URL can reach. |
| `features/` | One folder for each business domain, such as `features/customers/` or `features/billing/`. A domain holds all the code that it owns: its pages, widgets, state, API access and rules. A domain is an area of the business, not a page: it can have many pages, one page or no pages. |
| `shared/` | Reusable building blocks with no business owner and no app-level setup, that two or more domains need: design-system widgets, generic pipes and directives, pure helpers. |

The only files allowed directly in `src/app/` are the app root files: `app.ts`, `app.html`, the app styles, `app.config.ts` and `app.routes.ts`.

Do not create other layers, such as `pages/`, `components/` or `services/`.

### core/ or shared/?

Both hold code with no business owner. To choose, ask these questions in order:

1. Can a URL reach it? Then it is a page. It goes in `features/`, never in `core/` or `shared/`.
2. Does the app root set it up once, for example with a provider, an initializer or a script in `app.config.ts`? Or does it hold app-wide state that the whole app uses as one single instance, such as the user session? Put it in `core/`.
3. Does it use `core/` code? Put it in `core/`, because `shared/` cannot import `core/`. For example, a session-expiry dialog that reads the auth service goes in `core/`.
4. Otherwise, put it in `shared/`.

Features can call `core/` services at runtime. Calls from features do not make the code `shared/`.

`core/` can use `shared/` building blocks. For example, the main layout in `core/layout/` uses the shared button and tabs. Do not move a shared widget to `core/` because `core/` uses it.

## core/

```
core/<purpose>/<file>
```

- Each folder has one purpose, such as `core/http/`, `core/layout/` or `core/error-handling/`.
- Files sit flat in the purpose folder.
- `core/` does not use type folders.
- `app.config.ts` registers core providers. When core code needs configuration, give it a `provide<Purpose>()` function, and call that function from `app.config.ts`.

## features/ and shared/

```
features/<domain>/routes.ts
features/<domain>/index.ts
features/<domain>/<purpose>/<file>
features/<domain>/<type>/<purpose>/<file>
shared/<type>/<purpose>/<file>
```

In this block, `<type>` is `ui`, `data-access` or `util`. `shared/` can contain all four types, but a page always belongs to a domain, so a feature folder in `shared/` is rare.

- Only two files are allowed directly in a domain folder, and both are optional:
  - `routes.ts`: the domain's route tree. Only a domain with pages has it. See [routing](references/routing.md).
  - `index.ts`: the domain's public API, for other domains only. Create it only when another domain needs code from this domain. See [Domain public API](#domain-public-api).
- Do not put a type folder in another type folder, such as `contact-edit/ui/`. The group folders (`ui/`, `data-access/`, `util/`) are the only exception.

| Type | Contains | Must not contain |
|---|---|---|
| feature | One page or one user flow: the routed component, and, when the page needs them, its routes file, the guards that only this page uses, and the child components that only this page uses and that inject data-access or `core/` code. See [Child components](#child-components). | Reusable widgets, HTTP calls |
| ui | Presentational components, directives and pipes. They get data through inputs and report actions through outputs. | Services from data-access folders or `core/`, route definitions, HTTP, analytics calls |
| data-access | HTTP clients, stores and state, adapters to `core/` services (such as a domain analytics adapter), and resolvers that fetch data | Components |
| util | Pure TypeScript: types, interfaces, enums, constants and pure functions | Angular DI, HTTP, components |

Two domains using the same code does **not** make the code shared. If the `customers` domain owns the behavior, the code stays in `features/customers/`, even when `billing` also needs it. See [Cross-domain needs](#cross-domain-needs).

Types and interfaces that ui components need go in a util folder, because ui folders cannot import data-access folders.

### Kinds of domain

| Kind | Examples | Has `routes.ts` | Other domains use it through |
|---|---|---|---|
| Domain with pages | `customers`, `billing` | Yes | Lazy route mounts, and types from `index.ts` |
| Domain with one page | `dashboard`, `settings`, `errors` | Yes | A route |
| Domain with no pages | `pricing` (price rules that the cart, quotes and invoices use), `comments` (a comment thread widget that shows in several pages), `notifications` (an inbox store and the header bell) | No | Its `index.ts`, as a [provider domain](#provider-domains) |

A domain with no pages is still a business domain when one team owns its rules. Do not move it to `shared/` because several domains use it. If the app root sets it up once and the whole app uses one instance, such as the plan entitlements that load at login, it goes in `core/` instead.

## Inside a type folder

Folders do not copy the component tree. A template already shows which component uses which, so the folders do not show it again. A child component never goes in a sub-folder of its parent, even when only that parent uses it.

- A type folder has **one purpose**. A feature folder holds one page or one flow. A ui folder holds one widget, or one small family of widgets that are always used together.
- A purpose folder has no sub-folders. The deepest path is `features/<domain>/<type>/<purpose>/<file>`. Do not add folders such as `components/`, `services/`, `helpers/` or a folder for a child component.
- Keep the main entity's files together and flat: the component class, template, styles, spec, and private helpers that only it uses.
- When a folder starts to hold a second unrelated purpose, split it into a new type folder. Do not add sub-folders to hide the mix.
- A service that mixes HTTP or state with pure logic goes in two folders: the HTTP and state code in `data-access/<purpose>/`, and the pure logic in `util/<purpose>/`.
- Put one class in each file.
- Name files with kebab-case. Before you name a file, find the project's file-name convention. See [file-names.md](references/file-names.md).

### Child components

When a component uses a child component, put the child by the first rule that applies:

1. The child is a part of the parent widget, and never shows without the parent, such as an overlay on a camera view. Put it flat in the parent's folder. The child follows the type rules of that folder: in a ui folder, it cannot inject data-access or `core/` code.
2. The child is presentational and has its own purpose. Put it in `ui/<purpose>/`, even when only one parent uses it now.
3. The child injects data-access or `core/` code, and only one page uses it. Put it flat in that page's feature folder. A ui folder cannot hold it, because ui folders cannot import data-access folders or `core/`.
4. Two or more pages need a child from rule 3. Make the child presentational: move it to `ui/<purpose>/`, and let each page give it data through inputs and get its actions through outputs. Do not import one page's folder from another page.

### When a domain grows

If one group folder of a domain, such as `ui/`, has more than about 15 to 20 folders, the domain probably holds more than one business area. Tell the user, and propose how to split it into two domains. Do not add sub-folders to group the folders.

## Dependency rules

Every import must pass **both** tables.

Layer rules:

| From | May import |
|---|---|
| `core/` | `core/`, and the ui, data-access and util folders of `shared/` |
| `features/<domain>/` | the same domain, `shared/`, `core/`, and other domains' `index.ts` (types only, or runtime code from a [provider domain](#provider-domains)) |
| `shared/` | `shared/` only |
| `app.ts`, `app.html`, `app.config.ts`, `app.routes.ts`, domain `routes.ts` | anything they need to compose the app or the domain. From another domain, they import only `routes.ts` or `index.ts`. |

Type rules, in `features/` and `shared/`:

| From | May import |
|---|---|
| feature | ui, data-access, util, `core/` |
| ui | ui, util |
| data-access | data-access, util, `core/` |
| util | util |

More rules:

- A feature folder does not import another feature folder. Pages connect only through routes. See [routing](references/routing.md).
- A domain imports another domain only in three ways: a lazy route mount in its `routes.ts`, `import type` from the other domain's `index.ts`, and runtime code from the `index.ts` of a provider domain. See [Cross-domain needs](#cross-domain-needs).
- The type rules also apply to imports from another domain. For example, a ui folder can import another domain's widget, but not its store.
- Inside a domain, import files directly by relative path, such as `../ui/contact-card/contact-card`. Do not add `index.ts` files to type folders. Code in a domain never imports its own domain's `index.ts`.

No lint rule enforces these rules yet. Check them yourself before you finish: read the imports of every file that you created or changed.

## Decision checklist: where does X go?

1. Can a URL reach X? Then X is a page. Go to step 3.
2. Does X have no business owner? Use [core/ or shared/?](#core-or-shared) to choose between them.
3. Which business domain owns X? Put it in `features/<domain>/`. If no domain fits, ask the user before you create a new one.
4. Pick the type from the table above. Pick a `<purpose>` name that tells what the folder does. If X is a component that another component uses, follow [Child components](#child-components).
5. If a matching type folder already exists and X has the same purpose, add X there. If not, create a new type folder.
6. If X needs code from another domain, follow [Cross-domain needs](#cross-domain-needs).

## Cross-domain needs

When one domain needs another domain's behavior, choose one of these options:

- **The need is a page or a flow.** Mount the other domain's routes from this domain's `routes.ts` with lazy `loadChildren`. See [routing](references/routing.md).
- **The need is a type.** Export the type from the owner domain's `index.ts`, and import it with `import type`. See [Domain public API](#domain-public-api).
- **The code has no real business owner.** Move it to `shared/` or `core/`. Use [core/ or shared/?](#core-or-shared) to choose.
- **The need is runtime code, such as a service, a store, a function or a widget.** If the owner domain is already a [provider domain](#provider-domains), export the code from its `index.ts`, and import it from there. If not, stop and ask the user. Show the import, the consumers and the options. If the user approves, make the owner domain a provider domain.

### Domain public API

`features/<domain>/index.ts` is the only file that other domains can import. The one exception is a lazy route mount, which imports the other domain's `routes.ts`. The `index.ts` file is a contract with other domains, so keep it small.

```ts
// features/customers/index.ts
export type { Customer, CustomerId } from './util/customer-model/customer';
```

```ts
// features/billing/invoice-detail/invoice-detail.ts
import type { CustomerId } from '../../customers';
```

- Export only what another domain uses now. Export types with `export type`, from the domain's util folders.
- Other domains import types with `import type`. TypeScript removes these imports at build time, so the other domain gets no runtime code and no change to its lazy chunks.
- Export runtime code only from a [provider domain](#provider-domains).
- Never export routes or pages. Pages connect only through lazy route mounts.
- Never import another domain's internal files, such as `../../customers/util/customer-model/customer`. Import only from `../../customers`.
- If two domains import from each other's `index.ts`, the domain boundaries are probably wrong. Do not resolve this alone: tell the user, and show the imports in both directions.

### Provider domains

A provider domain is a domain whose `index.ts` can export runtime code: services, stores, functions and widgets. Domains with no pages, such as `pricing` or `comments`, are usually provider domains. The user approves a provider domain once. After that, add exports and consumers without asking again.

The first line of the `index.ts` file records the approval. Do not add this line without the user's approval:

```ts
// features/pricing/index.ts
// Provider domain: other domains can import runtime code from this file.
export { PriceCalculator } from './data-access/price-rules/price-calculator';
export type { Price } from './util/price-math/price';
```

```ts
// features/billing/data-access/invoice/invoice-store.ts
import { PriceCalculator, type Price } from '../../../pricing';
```

- Export only what other domains use now. Keep the private parts of the domain unexported.
- Show a widget from another domain inside a `@defer` block, so that its code loads in a separate chunk. `@defer` can split the code only if the file uses nothing else from that `index.ts` outside the `@defer` block.

  ```html
  <!-- features/customers/customer-overview/customer-overview.html -->
  @defer (on viewport) {
    <app-comment-thread [subjectId]="customerId()" />
  } @placeholder {
    <p>Loading comments...</p>
  }
  ```

- When a widget from another domain is a tab or a full area of a page, mount the other domain's routes instead. For example, `/customers/:customerId/comments` can mount routes from `comments`.
- A widget in the main layout, such as the notification bell, cannot go in `core/layout/`, because `core/` cannot import `features/`. Put the widget in the layout from `app.html` with content projection. The app root files can import any domain's `index.ts`.

  ```html
  <!-- app.html -->
  <app-main-layout>
    <app-notification-bell header-actions />
    <router-outlet />
  </app-main-layout>
  ```

## Routes and nested URLs

Deep URLs do not create deep folders. Each page is one feature folder, and the route tree connects the pages. Read [routing](references/routing.md) before you add or change a route.

## References

- [examples.md](references/examples.md): a complete example tree, correct and incorrect placements, and how to migrate a nested structure.
- [routing.md](references/routing.md): `routes.ts`, nested URLs, layouts with child routes, and routes mounted from other domains.
- [file-names.md](references/file-names.md): how to find the file-name convention from the project settings and the Angular version.
