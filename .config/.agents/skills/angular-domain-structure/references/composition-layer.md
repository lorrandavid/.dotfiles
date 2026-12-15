# Composition layer (optional)

Most apps do not need this layer. Read this file only when the app has two or more units, such as products, brands or sales channels, that each build their own journey from domains. For the rules, see [Composition layer (optional)](../SKILL.md#composition-layer-optional) and [Policy token](../SKILL.md#policy-token).

This file uses `products/` as the name of the layer, because the example app sells products. Use the name that the project chose, such as `brands/` or `channels/`.

## When to use it

| The app... | Structure |
|---|---|
| Has one product, or no products | No composition layer. `app.routes.ts` mounts the domains. |
| Has two or more products, even when they share few domains | Add the layer, such as `products/`. Domains in `features/` hold the capabilities, with names by goal, and each product composes them. |

Do not make each product a domain in `features/`, such as `features/flights/`. A product is a small app inside the app: it uses other domains, such as `payment`, and no domain uses it. Next to those domains in `features/`, the word "domain" has two meanings. In an app with only the flights product, there is no `features/flights/` folder: there are `features/flight-search/` and `features/seat-selection/`. Keep these domains when the app has more products.

Do not add the layer in advance. Add it when the second product arrives.

## Complete tree: a travel agency with two products

The products are flights and hotels. Both use the same steps: a short simulation, the registration, and the formalization. Each product changes some steps.

| Domain | Flights | Hotels |
|---|---|---|
| `simulation` | Mounts the routes, with a policy | Mounts the routes, with a policy |
| `register` | Mounts the routes. The policy makes the passport required. | Composes its own guest page: the screen is different |
| `formalization` | Mounts the routes | Mounts the routes |
| `seat-selection` | Mounts the routes | Not in the journey |

```
src/app/
├── app.routes.ts                           # mounts each product, and reservations and errors
│
├── core/
│   ├── auth/
│   ├── http/
│   └── layout/
│
├── features/                               # capabilities: they do not know that products exist
│   ├── simulation/
│   │   ├── routes.ts                       # SIMULATION_ROUTES
│   │   ├── index.ts                        # the policy token and its type, for composition only
│   │   ├── customer-identification/        # short identification: only the name, to start a request
│   │   ├── offer-comparison/
│   │   ├── ui/
│   │   ├── data-access/
│   │   │   ├── simulation/
│   │   │   └── simulation-policy/          # SIMULATION_POLICY token, no default
│   │   └── util/
│   │       └── simulation-policy/          # SimulationPolicy interface
│   ├── register/
│   │   ├── routes.ts                       # REGISTER_ROUTES
│   │   ├── index.ts                        # policy, and the widgets and store that hotels composes
│   │   ├── customer-registration/          # full registration with documents; built from ui/ and data-access/
│   │   ├── passport-registration/
│   │   ├── ui/
│   │   │   ├── traveler-form/
│   │   │   └── travel-document-fields/
│   │   ├── data-access/
│   │   │   ├── traveler/
│   │   │   └── register-policy/
│   │   └── util/
│   │       ├── traveler-model/
│   │       └── register-policy/
│   ├── formalization/
│   │   ├── routes.ts
│   │   ├── biometrics/
│   │   └── ...
│   ├── seat-selection/                     # only flights uses it, but it is a capability: it stays in features/
│   │   ├── routes.ts
│   │   ├── seat-map-page/
│   │   ├── ui/
│   │   └── data-access/
│   ├── reservations/                       # not in a product journey: app.routes.ts mounts it
│   │   ├── routes.ts
│   │   ├── reservation-list/
│   │   └── reservation-detail/
│   └── errors/
│
├── products/                               # composition only
│   ├── flights/
│   │   ├── routes.ts                       # FLIGHTS_ROUTES: the journey
│   │   ├── flights-journey-layout/         # stepper + <router-outlet>
│   │   └── util/
│   │       ├── flights-simulation-policy/
│   │       └── flights-register-policy/
│   └── hotels/
│       ├── routes.ts                       # HOTELS_ROUTES
│       ├── hotels-journey-layout/
│       ├── guest-registration/             # composed page: uses register's ui and data-access
│       └── util/
│           └── hotels-simulation-policy/
│
└── shared/
    ├── ui/
    │   ├── stepper/
    │   └── date-range-picker/
    └── util/
```

## Routes

```
/flights                            products/flights/flights-journey-layout
    /simulation    → features/simulation routes      + flights simulation policy
    /seats         → features/seat-selection routes
    /register      → features/register routes        + flights register policy
    /formalization → features/formalization routes
/hotels                             products/hotels/hotels-journey-layout
    /simulation    → features/simulation routes      + hotels simulation policy
    /register      → products/hotels/guest-registration (composed page)
    /formalization → features/formalization routes
/reservations                       features/reservations routes
```

```ts
// products/flights/routes.ts
import { Routes } from '@angular/router';
import { REGISTER_POLICY } from '../../features/register';
import { SIMULATION_POLICY } from '../../features/simulation';
import { FLIGHTS_REGISTER_POLICY } from './util/flights-register-policy/flights-register-policy';
import { FLIGHTS_SIMULATION_POLICY } from './util/flights-simulation-policy/flights-simulation-policy';

export const FLIGHTS_ROUTES: Routes = [
  {
    path: '',
    loadComponent: () => import('./flights-journey-layout/flights-journey-layout').then(m => m.FlightsJourneyLayout),
    children: [
      { path: '', pathMatch: 'full', redirectTo: 'simulation' },
      {
        path: 'simulation',
        providers: [{ provide: SIMULATION_POLICY, useValue: FLIGHTS_SIMULATION_POLICY }],
        loadChildren: () => import('../../features/simulation/routes').then(m => m.SIMULATION_ROUTES),
      },
      {
        path: 'seats',
        loadChildren: () => import('../../features/seat-selection/routes').then(m => m.SEAT_SELECTION_ROUTES),
      },
      {
        path: 'register',
        providers: [{ provide: REGISTER_POLICY, useValue: FLIGHTS_REGISTER_POLICY }],
        loadChildren: () => import('../../features/register/routes').then(m => m.REGISTER_ROUTES),
      },
      {
        path: 'formalization',
        loadChildren: () => import('../../features/formalization/routes').then(m => m.FORMALIZATION_ROUTES),
      },
    ],
  },
];
```

```ts
// app.routes.ts
export const appRoutes: Routes = [
  { path: 'flights', loadChildren: () => import('./products/flights/routes').then(m => m.FLIGHTS_ROUTES) },
  { path: 'hotels', loadChildren: () => import('./products/hotels/routes').then(m => m.HOTELS_ROUTES) },
  { path: 'reservations', loadChildren: () => import('./features/reservations/routes').then(m => m.RESERVATIONS_ROUTES) },
  { path: '**', loadChildren: () => import('./features/errors/routes').then(m => m.ERRORS_ROUTES) },
];
```

A product's `routes.ts` imports policy tokens from a domain's `index.ts` at runtime. If that `index.ts` also exports components, check that the product's route chunk does not contain them.

## Policies

```ts
// products/flights/util/flights-register-policy/flights-register-policy.ts
import type { RegisterPolicy } from '../../../../features/register';

export const FLIGHTS_REGISTER_POLICY = {
  passportRequired: true,
  maxTravelers: 9,
} satisfies RegisterPolicy;
```

```ts
// features/register/index.ts
export type { RegisterPolicy } from './util/register-policy/register-policy';

// For composition only.
export { REGISTER_POLICY } from './data-access/register-policy/register-policy-token';
export { TravelerForm } from './ui/traveler-form/traveler-form';
export { TravelerStore } from './data-access/traveler/traveler-store';
```

Hotels does not provide `REGISTER_POLICY`, because hotels does not mount the register routes. Its composed page gives the widgets their data through inputs.

## Correct placements

| File | Folder | Reason |
|---|---|---|
| The journey of the flights product | `products/flights/routes.ts` | A product composes domains with routes |
| The stepper with the steps of the flights journey | `products/flights/flights-journey-layout/` | The steps and their order belong to the product |
| The generic stepper widget | `shared/ui/stepper/` | No business owner |
| Passport required for flights | `products/flights/util/flights-register-policy/` | A value that changes by product: the domain asks for it through a policy |
| The `RegisterPolicy` interface and its token | `features/register/util/register-policy/` and `features/register/data-access/register-policy/` | The domain owns the contract |
| The hotels guest page with a different layout | `products/hotels/guest-registration/` | The product changes the screen, so it composes a page from register's ui and data-access |
| A child component that injects register's store, and only the hotels guest page uses it | Flat in `products/hotels/guest-registration/` | A composed page follows the child component rules |
| A hotels guest registration with its own API and rules | `features/guest-registration/`, mounted by `products/hotels/routes.ts` | It is a capability, not composition, even with one product |
| Seat selection, used only by flights | `features/seat-selection/` | It has a store, an API and rules. A capability stays in `features/`, even with one product. |
| Short customer identification that starts a request | `features/simulation/customer-identification/` | Its goal is to start a simulation, not to register the customer |
| Reservation list | `features/reservations/`, mounted by `app.routes.ts` | It is not a step of a product journey |

## Incorrect placements

```
products/flights/registration/registration.ts with only <app-customer-registration />  ❌ wrapper page
  -> mount features/register routes from products/flights/routes.ts
features/register reads route.data.product                                            ❌ the domain knows the product
  -> inject REGISTER_POLICY
features/register/customer-registration has if (product === 'flights')                ❌ the domain knows the product
  -> a field in RegisterPolicy
REGISTER_POLICY with a default value (FLIGHTS)                                        ❌ hides a missing configuration
products/flights/data-access/seat/                                                    ❌ a product has no data-access
  -> features/seat-selection/data-access/seat/
products/flights/ui/flight-card/                                                      ❌ a product has no ui
  -> the ui folder of the owner domain
products/hotels imports products/flights                                              ❌ product -> product
  -> move the code to a domain in features/
features/register imports products/flights                                            ❌ features -> products
features/products/util/product-policy/ with the rules of every domain                ❌ one policy for every domain
  -> one policy for each domain, owned by the domain
RegisterPolicy with showDocumentFields and useCompactLayout                           ❌ screen flags in a policy
  -> the product composes its page
features/flights/ with flight-search/, seat-selection/ and a journey routes.ts         ❌ a product as a domain
  -> features/flight-search/, features/seat-selection/, and products/flights/routes.ts
products/flights/ and features/flights/ in the same app                               ❌ one name with two meanings
src/app/products/ and src/app/channels/ in the same app                               ❌ an app has one composition layer at most
products/hotels/guest-registration/guest-registration-api.ts                          ❌ a composed page has no API of its own
  -> a new domain, such as features/guest-registration/, that hotels mounts
products/ in an app with one product                                                  ❌ not needed
  -> app.routes.ts mounts the domains
```

## Add a product

1. Create `products/<product>/routes.ts` with the journey. Mount the domains that the product reuses.
2. For each mounted domain that has a policy token, create `products/<product>/util/<product>-<domain>-policy/`, and provide it in the route.
3. When the product changes a domain's screen, create a composed page in `products/<product>/<purpose>/`.
4. When the product needs code that another product has, move that code from the other product to a domain in `features/`. Do not import the other product.
5. Mount the product's routes in `app.routes.ts`.

## Add the layer to an existing app

When the second product arrives in an app with no `products/` layer:

1. Ask the user before you create `products/`.
2. Create `products/<product>/routes.ts` for each product. Move the route composition of each product from `app.routes.ts` and from the domains' `routes.ts` files to the product's `routes.ts`.
3. Find the places where a domain knows the product, such as `if (product === X)` or `route.data.product`. Replace each one with a field in that domain's policy.
4. Move a product-only page that has a store, an API or rules to a domain in `features/`. Keep only composition in `products/`.
