# Examples

## Complete tree: a B2B CRM

The file names in these examples use the Angular 20 defaults. Before you copy a file name, find the project's convention. See [file-names.md](file-names.md).

```
src/app/
├── app.ts
├── app.html                                  # <app-main-layout> wraps <router-outlet>, projects the notification bell
├── app.config.ts                             # interceptors, ErrorHandler, provideTagging(), router
├── app.routes.ts                             # one loadChildren per domain with pages + not-found
│
├── core/
│   ├── auth/
│   │   └── auth-session.ts                   # the user session: one instance for the whole app
│   ├── http/
│   │   ├── auth-interceptor.ts
│   │   └── error-interceptor.ts
│   ├── error-handling/
│   │   └── global-error-handler.ts
│   ├── layout/                               # rendered by app.html
│   │   ├── main-layout.ts|html|scss
│   │   └── side-nav.ts|html|scss
│   └── tagging/                              # set up once in app.config.ts; features call the facade
│       ├── tag-event.ts
│       ├── tagging-facade.ts
│       ├── provide-tagging.ts
│       ├── gtm-tagging.ts
│       └── noop-tagging.ts
│
├── features/
│   ├── dashboard/                            # domain with one page
│   │   ├── routes.ts                         # DASHBOARD_ROUTES: one loadComponent
│   │   └── home/                             # /dashboard
│   │       └── home.ts|html|scss
│   ├── customers/                            # domain with pages
│   │   ├── routes.ts                         # CUSTOMERS_ROUTES
│   │   ├── index.ts                          # public API for other domains: export type { Customer, CustomerId }
│   │   ├── customer-list/                    # /customers
│   │   ├── customer-create/                  # /customers/new
│   │   ├── customer-layout/                  # /customers/:customerId (tabs + <router-outlet>)
│   │   │   └── customer-layout.ts|html|scss
│   │   ├── customer-overview/                # .../overview; shows the comment thread in a @defer block
│   │   ├── contact-list/                     # .../contacts
│   │   ├── contact-detail/                   # .../contacts/:contactId
│   │   │   ├── contact-detail.ts|html|scss
│   │   │   └── contact-activity-panel.ts|html  # child component that injects ContactStore; only this page uses it
│   │   ├── contact-edit/                     # .../contacts/:contactId/edit
│   │   │   ├── contact-edit.routes.ts        # only this page has a routes file: it has its own guard
│   │   │   ├── contact-edit.ts|html|scss
│   │   │   ├── contact-edit.spec.ts
│   │   │   └── contact-edit-guard.ts         # unsaved-changes guard, only this page uses it
│   │   ├── ui/
│   │   │   ├── contact-card/                 # used by contact list and contact detail
│   │   │   │   └── contact-card.ts|html|scss
│   │   │   ├── contact-photo/
│   │   │   │   ├── contact-photo.ts|html|scss
│   │   │   │   └── photo-status-overlay.ts   # part of the contact photo: never shows without it
│   │   │   └── address-picker/               # presentational; only the contact edit page uses it now
│   │   ├── data-access/
│   │   │   ├── customer/
│   │   │   │   ├── customer-store.ts
│   │   │   │   ├── customer-api.ts
│   │   │   │   └── customer-resolver.ts
│   │   │   ├── contact/
│   │   │   │   ├── contact-store.ts
│   │   │   │   └── contact-api.ts
│   │   │   └── analytics/
│   │   │       ├── customer-analytics.ts     # converts customer actions into core/tagging events
│   │   │       └── customer-tags.ts
│   │   └── util/
│   │       └── customer-model/
│   │           ├── customer.ts               # Customer type
│   │           └── contact.ts                # Contact type, used by the contact card
│   ├── billing/
│   │   ├── routes.ts                         # BILLING_ROUTES and CUSTOMER_INVOICES_ROUTES
│   │   ├── invoice-list/
│   │   ├── invoice-detail/
│   │   ├── ui/
│   │   │   └── invoice-status-badge/
│   │   └── data-access/
│   │       └── invoice/                      # the invoice store uses PriceCalculator from pricing
│   ├── pricing/                              # domain with no pages: a provider domain
│   │   ├── index.ts                          # "Provider domain" line; exports PriceCalculator, type Price
│   │   ├── data-access/
│   │   │   └── price-rules/
│   │   │       ├── price-calculator.ts
│   │   │       └── price-rules-api.ts
│   │   └── util/
│   │       └── price-math/
│   │           ├── price.ts                  # Price type
│   │           └── apply-discount.ts
│   ├── comments/                             # domain with no pages: a provider domain with a widget
│   │   ├── index.ts                          # "Provider domain" line; exports CommentThread
│   │   ├── ui/
│   │   │   └── comment-thread/
│   │   └── data-access/
│   │       └── comment/
│   ├── notifications/                        # domain with no pages: app.html projects the bell
│   │   ├── index.ts                          # "Provider domain" line; exports NotificationBell
│   │   ├── ui/
│   │   │   └── notification-bell/
│   │   └── data-access/
│   │       └── inbox/
│   └── errors/                               # domain with one page
│       ├── routes.ts                         # ERRORS_ROUTES: one loadComponent
│       └── not-found/
│           └── not-found.ts|html|scss
│
└── shared/
    ├── ui/
    │   ├── tabs/
    │   ├── button/
    │   └── date-format/                      # date pipe
    └── util/
        └── date/
```

## Pages with no business owner

A URL can reach a page, so the page never goes in `core/` or `shared/`. Give pages with no business owner, such as not-found or forbidden, their own small domain named by purpose, for example `features/errors/not-found/`.

## Correct placements

| File | Folder | Reason |
|---|---|---|
| HTTP auth interceptor | `core/http/` | `app.config.ts` registers it once, for the whole app |
| Auth session used by the interceptor and by features | `core/auth/` | It holds the user session, and the whole app uses one instance |
| Main layout with navigation | `core/layout/` | `app.html` renders it, and no URL reaches it. It can use shared ui folders, such as the button and tabs. |
| Tagging facade and vendor code | `core/tagging/` | `app.config.ts` sets it up once, and the whole app uses one instance. Features calling it does not make it `shared/`. |
| Customers route tree | `features/customers/routes.ts` | Each domain with pages has one route tree |
| Price rules that the cart, quotes and invoices use | `features/pricing/data-access/price-rules/` | The pricing team owns the rules, so it is a domain, not `shared/`. Its `index.ts` exports `PriceCalculator` as a provider domain. |
| Comment thread on the customer page and the invoice page | `features/comments/ui/comment-thread/` | The comments domain owns it. Pages show it in a `@defer` block. |
| Notification bell in the header | `features/notifications/ui/notification-bell/` | `core/layout/` cannot import it, so `app.html` projects it into the layout |
| Plan entitlements loaded at login | `core/entitlements/` | The app root sets them up once, and the whole app uses one instance |
| `CustomerId` type that the invoice detail page needs | `features/customers/util/customer-model/`, exported with `export type` from `features/customers/index.ts` | The customers domain owns the type. Billing imports it with `import type` from `features/customers`. |
| Customer analytics adapter | `features/customers/data-access/analytics/` | The customers domain owns its tag values and actions |
| Unsaved-changes guard for the contact edit page | `features/customers/contact-edit/` | Only that page uses it |
| Contact card used on two customer pages | `features/customers/ui/contact-card/` | Presentational, and the customers domain owns it |
| Address picker that only the contact edit page uses | `features/customers/ui/address-picker/` | Presentational, with its own purpose. One user today does not put it in the page's folder. |
| Status overlay on the contact photo | `features/customers/ui/contact-photo/`, flat next to `contact-photo.ts` | It is a part of the contact photo widget, and never shows without it |
| Activity panel that injects `ContactStore`, on the contact detail page only | `features/customers/contact-detail/`, flat next to `contact-detail.ts` | It injects data-access code, so a ui folder cannot hold it. Only one page uses it. |
| The same activity panel, when a second page needs it | `features/customers/ui/contact-activity-panel/` | Make it presentational: each page reads the store and gives the panel data through inputs |
| Store that loads a customer | `features/customers/data-access/customer/` | State and HTTP for one resource |
| `Contact` type used by a ui component | `features/customers/util/customer-model/` | ui folders cannot import data-access folders |
| Date formatting pipe used by all domains | `shared/ui/date-format/` | No business owner, no app-level setup |

## Incorrect placements

```
src/app/customers/...                                         ❌ domain outside features/
src/app/core/not-found/...                                    ❌ a URL reaches it; put it in features/errors/
src/app/shared/data-access/tagging/...                        ❌ the app root sets it up once; use core/tagging/
src/app/features/customers/contact-api.ts                     ❌ file directly in a domain folder
src/app/shared/ui/contact-card/                               ❌ the customers domain owns contacts
the shared button injects the auth session                    ❌ shared -> core
the contact detail page imports the contact edit page         ❌ feature -> feature
the contact card injects ContactStore                         ❌ ui -> data-access
the contact card injects TaggingFacade                        ❌ ui -> core
features/billing imports features/customers/util/...          ❌ import of another domain's internal file
  -> import type { CustomerId } from '../../customers'
import { CustomerId } from '../../customers'                    ❌ type import without `import type`
  -> import type { CustomerId } from '../../customers'
features/billing imports CustomerStore from customers          ❌ runtime code across domains without approval
features/customers/index.ts exports CUSTOMERS_ROUTES           ❌ routes and pages never go in index.ts
features/customers/index.ts exports CustomerStore               ❌ runtime code from a domain that is not a provider domain
features/pricing/routes.ts with no routes                       ❌ a domain with no pages has no routes.ts
src/app/shared/data-access/price-rules/                         ❌ the pricing team owns the rules
core/layout/ imports the notification bell                      ❌ core -> features; project it from app.html
customer-list/customer-list.routes.ts with one plain route      ❌ a page without its own guard, children or providers uses loadComponent
features/customers/contact-list imports '../index'             ❌ a domain never imports its own index.ts
src/app/features/customers/ui/contact-card/index.ts            ❌ no index.ts in type folders
an invoice list page in features/customers/                   ❌ billing owns invoices
  -> mount billing's routes from features/customers/routes.ts
src/app/features/customers/feature-contact-edit/              ❌ type prefix on a folder
  -> contact-edit/
src/app/features/customers/ui-contact-card/                   ❌ type prefix instead of a group folder
  -> ui/contact-card/
src/app/features/customers/contacts/                          ❌ one feature folder for three pages
  -> contact-list/, contact-detail/, contact-edit/
src/app/features/customers/contact-edit/components/...        ❌ sub-folder to hide a second purpose
src/app/features/customers/contact-edit/ui/...                ❌ group folder inside a feature folder
src/app/features/customers/ui/contact-card.ts                 ❌ file directly in a group folder
  -> ui/contact-card/contact-card.ts
src/app/features/customers/ui/contact-form/address-picker/    ❌ child component in a sub-folder of its parent
  -> ui/address-picker/
src/app/features/customers/contact-edit/helpers/              ❌ sub-folder in a purpose folder
  -> files flat in contact-edit/, or a new util/<purpose>/ folder
src/app/features/customers/ui/forms/contact-form/             ❌ sub-folder to group a large ui/ folder
  -> ui/contact-form/; if ui/ has too many folders, propose a domain split
the contact list page imports contact-detail/contact-activity-panel.ts  ❌ feature -> feature for a shared child
  -> make it presentational in ui/contact-activity-panel/
```

## Migrate a nested structure

Many codebases put folders in the shape of the component tree, with `containers/`, `components/` and `services/` folders at many levels. Each level of the old path becomes a folder next to the others:

| Old folder | New folder |
|---|---|
| `containers/<page>/` | `<page>/` (feature) |
| `components/<widget>/` | `ui/<widget>/` |
| `.../components/<widget>/components/<child>/` | `ui/<child>/`, next to `ui/<widget>/`. Use [Child components](../SKILL.md#child-components) when the child injects data-access code or is a part of the parent. |
| `services/<name>.service.ts` with HTTP or state | `data-access/<purpose>/` |
| `services/<name>.service.ts` with pure logic only | `util/<purpose>/` |
| `services/<name>.service.ts` with both | Split it: one file in `data-access/<purpose>/`, one in `util/<purpose>/` |
| `models/`, `interfaces/`, `enums/` | `util/<purpose>/`, named by the purpose, not by the kind of file |

Example. Old path, 10 levels below `features/`:

```
features/customers/containers/contact-edit/components/contact-form/components/address-picker/services/address-lookup.service.ts
```

New paths, 4 levels at most:

```
features/customers/contact-edit/contact-edit.ts                       # the old container
features/customers/ui/contact-form/contact-form.ts                    # the old contact-form component
features/customers/ui/address-picker/address-picker.ts                # the old address-picker component
features/customers/data-access/address-lookup/address-lookup-api.ts   # HTTP part of the old service
features/customers/util/address-format/address-format.ts              # pure part of the old service
```

The old smart and presentational split stays: containers become feature folders, and components become ui folders. Only the nesting goes away.

Move old files only when the user asks. Put new files in the new structure at once.
