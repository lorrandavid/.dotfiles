# Examples

## Complete tree: a B2B CRM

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

## Pages with no business owner

A URL can reach a page, so the page never goes in `core/` or `shared/`. Give pages with no business owner, such as not-found or forbidden, their own small domain named by purpose, for example `features/errors/feat-not-found/`.

## Correct placements

| File | Folder | Reason |
|---|---|---|
| HTTP auth interceptor | `core/http/` | `app.config.ts` registers it once, for the whole app |
| Auth service used by the interceptor and by features | `core/auth/` | `core/` code needs it, and `core/` cannot import `shared/` |
| Main layout with navigation | `core/layout/` | `app.html` renders it, and no URL reaches it |
| Tagging facade and vendor code | `core/tagging/` | `app.config.ts` sets it up once, and the whole app uses one instance. Features calling it does not make it `shared/`. |
| Customer analytics adapter | `features/customers/data-access-analytics/` | The customers domain owns its tag values and actions |
| Unsaved-changes guard for the contact edit page | `features/customers/feat-contact-edit/` | Only that page uses it |
| Contact card used on two customer pages | `features/customers/ui-contact-card/` | Presentational, and the customers domain owns it |
| Store that loads a customer | `features/customers/data-access-customer/` | State and HTTP for one resource |
| `Contact` type used by a `ui-` component | `features/customers/util-customer-model/` | `ui-` cannot import `data-access-` |
| Date formatting pipe used by all domains | `shared/ui-date-format/` | No business owner, no app-level setup |

## Incorrect placements

```
src/app/customers/...                                         ❌ domain outside features/
src/app/core/not-found/...                                    ❌ a URL reaches it; use features/errors/feat-not-found/
src/app/shared/data-access-tagging/...                        ❌ the app root sets it up once; use core/tagging/
src/app/features/customers/contacts/contact-edit.component.ts ❌ folder without a type prefix
src/app/features/customers/feat-contacts/                     ❌ one feat folder for three pages
  -> feat-contact-list/, feat-contact-detail/, feat-contact-edit/
src/app/features/customers/feat-contact-edit/components/...   ❌ sub-folder to hide a second purpose
src/app/features/customers/contact.service.ts                 ❌ file directly in a domain folder
src/app/shared/ui-contact-card/                               ❌ the customers domain owns contacts
src/app/features/customers/feat-invoice-list/                 ❌ billing owns invoices
  -> mount billing's routes from features/customers/routes.ts
core/layout imports shared/ui-button                          ❌ core -> shared
feat-contact-detail imports ../feat-contact-edit/...          ❌ feat -> feat
ui-contact-card injects ContactStore                          ❌ ui -> data-access
ui-contact-card injects TaggingFacade                         ❌ ui -> core
features/billing imports features/customers/...              ❌ domain -> other domain
```
