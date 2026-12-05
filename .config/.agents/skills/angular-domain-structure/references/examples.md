# Examples

## Complete tree: a B2B CRM, Nx style

```
src/app/
├── app.ts
├── app.html                                  # <app-main-layout> wraps <router-outlet>
├── app.config.ts                             # interceptors, ErrorHandler, provideTagging(), router
├── app.routes.ts                             # one loadChildren per domain + not-found
│
├── core/
│   ├── auth/
│   │   └── auth.service.ts                   # the interceptor needs it, so it stays in core
│   ├── http/
│   │   ├── auth.interceptor.ts
│   │   └── error.interceptor.ts
│   ├── error-handling/
│   │   └── global-error-handler.ts
│   ├── layout/                               # rendered by app.html
│   │   ├── main-layout.component.ts|html|scss
│   │   └── side-nav.component.ts|html|scss
│   └── tagging/                              # set up once in app.config.ts; features call the facade
│       ├── tag-event.ts
│       ├── tagging.facade.ts
│       ├── provide-tagging.ts
│       ├── gtm-tagging.ts
│       └── noop-tagging.ts
│
├── features/
│   ├── customers/
│   │   ├── routes.ts                         # CUSTOMERS_ROUTES
│   │   ├── feat-customer-list/               # /customers
│   │   ├── feat-customer-create/             # /customers/new
│   │   ├── feat-customer-layout/             # /customers/:customerId (tabs + <router-outlet>)
│   │   │   └── customer-layout.component.ts|html|scss
│   │   ├── feat-customer-overview/           # .../overview
│   │   ├── feat-contact-list/                # .../contacts
│   │   ├── feat-contact-detail/              # .../contacts/:contactId
│   │   ├── feat-contact-edit/                # .../contacts/:contactId/edit
│   │   │   ├── contact-edit.routes.ts
│   │   │   ├── contact-edit.component.ts|html|scss
│   │   │   ├── contact-edit.component.spec.ts
│   │   │   └── contact-edit.guard.ts         # unsaved-changes guard, only this page uses it
│   │   ├── ui-contact-card/                  # used by contact list and contact detail
│   │   │   └── contact-card.component.ts|html|scss
│   │   ├── data-access-customer/
│   │   │   ├── customer.store.ts
│   │   │   ├── customer-api.service.ts
│   │   │   └── customer.resolver.ts
│   │   ├── data-access-contact/
│   │   │   ├── contact.store.ts
│   │   │   └── contact-api.service.ts
│   │   ├── data-access-analytics/
│   │   │   ├── customer-analytics.ts         # converts customer actions into core/tagging events
│   │   │   └── customer-tags.ts
│   │   └── util-customer-model/
│   │       ├── customer.ts                   # Customer type
│   │       └── contact.ts                    # Contact type, used by ui-contact-card
│   ├── billing/
│   │   ├── routes.ts                         # BILLING_ROUTES and CUSTOMER_INVOICES_ROUTES
│   │   ├── feat-invoice-list/
│   │   ├── feat-invoice-detail/
│   │   ├── ui-invoice-status-badge/
│   │   └── data-access-invoice/
│   └── errors/
│       └── feat-not-found/
│           ├── not-found.routes.ts
│           └── not-found.component.ts|html|scss
│
└── shared/
    ├── ui-tabs/
    ├── ui-button/
    ├── ui-date-format/                       # date pipe
    └── util-date/
```

## The same app, Angular style

`core/` and the app root files are the same in both styles. Only `features/` and `shared/` change:

```
src/app/
├── features/
│   ├── customers/
│   │   ├── routes.ts                         # CUSTOMERS_ROUTES
│   │   ├── customer-list/                    # /customers
│   │   ├── customer-create/                  # /customers/new
│   │   ├── customer-layout/                  # /customers/:customerId (tabs + <router-outlet>)
│   │   │   └── customer-layout.component.ts|html|scss
│   │   ├── customer-overview/                # .../overview
│   │   ├── contact-list/                     # .../contacts
│   │   ├── contact-detail/                   # .../contacts/:contactId
│   │   ├── contact-edit/                     # .../contacts/:contactId/edit
│   │   │   ├── contact-edit.routes.ts
│   │   │   ├── contact-edit.component.ts|html|scss
│   │   │   ├── contact-edit.component.spec.ts
│   │   │   └── contact-edit.guard.ts         # unsaved-changes guard, only this page uses it
│   │   ├── ui/
│   │   │   └── contact-card/                 # used by contact list and contact detail
│   │   │       └── contact-card.component.ts|html|scss
│   │   ├── data-access/
│   │   │   ├── customer/
│   │   │   │   ├── customer.store.ts
│   │   │   │   ├── customer-api.service.ts
│   │   │   │   └── customer.resolver.ts
│   │   │   ├── contact/
│   │   │   │   ├── contact.store.ts
│   │   │   │   └── contact-api.service.ts
│   │   │   └── analytics/
│   │   │       ├── customer-analytics.ts
│   │   │       └── customer-tags.ts
│   │   └── util/
│   │       └── customer-model/
│   │           ├── customer.ts
│   │           └── contact.ts
│   ├── billing/
│   │   ├── routes.ts
│   │   ├── invoice-list/
│   │   ├── invoice-detail/
│   │   ├── ui/
│   │   │   └── invoice-status-badge/
│   │   └── data-access/
│   │       └── invoice/
│   └── errors/
│       └── not-found/
│           ├── not-found.routes.ts
│           └── not-found.component.ts|html|scss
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

A URL can reach a page, so the page never goes in `core/` or `shared/`. Give pages with no business owner, such as not-found or forbidden, their own small domain named by purpose, for example `features/errors/feat-not-found/` in Nx style or `features/errors/not-found/` in Angular style.

## Correct placements

| File | Nx style | Angular style | Reason |
|---|---|---|---|
| HTTP auth interceptor | `core/http/` | `core/http/` | `app.config.ts` registers it once, for the whole app |
| Auth service used by the interceptor and by features | `core/auth/` | `core/auth/` | `core/` code needs it, and `core/` cannot import `shared/` |
| Main layout with navigation | `core/layout/` | `core/layout/` | `app.html` renders it, and no URL reaches it |
| Tagging facade and vendor code | `core/tagging/` | `core/tagging/` | `app.config.ts` sets it up once, and the whole app uses one instance. Features calling it does not make it `shared/`. |
| Customer analytics adapter | `features/customers/data-access-analytics/` | `features/customers/data-access/analytics/` | The customers domain owns its tag values and actions |
| Unsaved-changes guard for the contact edit page | `features/customers/feat-contact-edit/` | `features/customers/contact-edit/` | Only that page uses it |
| Contact card used on two customer pages | `features/customers/ui-contact-card/` | `features/customers/ui/contact-card/` | Presentational, and the customers domain owns it |
| Store that loads a customer | `features/customers/data-access-customer/` | `features/customers/data-access/customer/` | State and HTTP for one resource |
| `Contact` type used by a ui component | `features/customers/util-customer-model/` | `features/customers/util/customer-model/` | ui folders cannot import data-access folders |
| Date formatting pipe used by all domains | `shared/ui-date-format/` | `shared/ui/date-format/` | No business owner, no app-level setup |

## Incorrect placements

These mistakes are wrong in both styles:

```
src/app/customers/...                                         ❌ domain outside features/
src/app/core/not-found/...                                    ❌ a URL reaches it; put it in features/errors/
src/app/shared/<data-access folder>/...                       ❌ tagging: the app root sets it up once; use core/tagging/
src/app/features/customers/contact.service.ts                 ❌ file directly in a domain folder
src/app/shared/<ui folder for the contact card>/              ❌ the customers domain owns contacts
core/layout imports a shared ui folder                        ❌ core -> shared
the contact detail page imports the contact edit page         ❌ feat -> feat
the contact card injects ContactStore                         ❌ ui -> data-access
the contact card injects TaggingFacade                        ❌ ui -> core
features/billing imports features/customers/...               ❌ domain -> other domain
an invoice list page in features/customers/                   ❌ billing owns invoices
  -> mount billing's routes from features/customers/routes.ts
```

Nx style:

```
src/app/features/customers/contacts/contact-edit.component.ts ❌ folder without a type prefix
src/app/features/customers/feat-contacts/                     ❌ one feat folder for three pages
  -> feat-contact-list/, feat-contact-detail/, feat-contact-edit/
src/app/features/customers/feat-contact-edit/components/...   ❌ sub-folder to hide a second purpose
src/app/features/customers/ui/contact-card/                   ❌ Angular-style group folder in an Nx workspace
  -> ui-contact-card/
```

Angular style:

```
src/app/features/customers/feat-contact-edit/                 ❌ Nx-style prefix outside an Nx workspace
  -> contact-edit/
src/app/features/customers/ui-contact-card/                   ❌ Nx-style prefix outside an Nx workspace
  -> ui/contact-card/
src/app/features/customers/contacts/                          ❌ one feat folder for three pages
  -> contact-list/, contact-detail/, contact-edit/
src/app/features/customers/contact-edit/components/...        ❌ sub-folder to hide a second purpose
src/app/features/customers/contact-edit/ui/...                ❌ group folder inside a feat folder
src/app/features/customers/ui/contact-card.component.ts       ❌ file directly in a group folder
  -> ui/contact-card/contact-card.component.ts
```
