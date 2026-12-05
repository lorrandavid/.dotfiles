# Routing

Routes connect pages. Folders do not follow the URL. A URL with five segments can map to five feat folders that sit side by side in one domain.

The examples on this page use Nx-style folder names. In Angular style, only the import paths change. See [Angular-style paths](#angular-style-paths).

## Where routes live

| File | Contains |
|---|---|
| `src/app/app.routes.ts` | One lazy `loadChildren` for each domain, and the not-found route. Nothing else. The root layout is in `core/layout/`, and `app.html` renders it. It is not a route. |
| `features/<domain>/routes.ts` | The domain's route tree. It connects the domain's feat folders, attaches layouts, and adds domain-level providers and data resolvers. It exports `<DOMAIN>_ROUTES`. |
| `<page>.routes.ts` in a feat folder | The routes of one page: its path-relative entries, its component, and the guards that only this page uses. It exports `<PAGE>_ROUTES`. |

## Two kinds of feat folder

- **A page folder** shows one page or one flow. It has a `<page>.routes.ts` file. The domain's `routes.ts` loads that file with `loadChildren`.
- **A layout folder** has a `<router-outlet>` that shows child pages, for example a customer page with tabs. It has no routes file. The domain's `routes.ts` loads its component with `loadComponent` and attaches the child pages as `children`. A layout folder cannot load its own children, because a feat folder does not import another feat folder.

## Guards, resolvers and providers

- Put a guard that only one page uses in that page's feat folder, and reference it from that page's `<page>.routes.ts`. It stays in the page's lazy chunk.
- Put a resolver that fetches domain data in a data-access folder. The domain's `routes.ts` imports it statically. This is cheap, because data-access folders contain no components.
- Put services that the whole domain shares, such as a domain analytics adapter, in the `providers` of the domain's top route.
- Reference guards and resolvers directly, for example `canDeactivate: [contactEditGuard]`. Do not put `() => import(...)` inside a guard array. That function returns a Promise of the guard, not a guard result.

## Example

URLs:

```
/customers
/customers/new
/customers/:customerId                      -> redirects to overview
/customers/:customerId/overview
/customers/:customerId/contacts
/customers/:customerId/contacts/:contactId
/customers/:customerId/contacts/:contactId/edit
/customers/:customerId/invoices             -> billing owns this
/customers/:customerId/invoices/:invoiceId  -> billing owns this
/billing/invoices
/billing/invoices/:invoiceId
```

### `app.routes.ts`

```ts
import { Routes } from '@angular/router';

export const appRoutes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'customers' },
  { path: 'customers', loadChildren: () => import('./features/customers/routes').then(m => m.CUSTOMERS_ROUTES) },
  { path: 'billing', loadChildren: () => import('./features/billing/routes').then(m => m.BILLING_ROUTES) },
  { path: '**', loadChildren: () => import('./features/errors/feat-not-found/not-found.routes').then(m => m.NOT_FOUND_ROUTES) },
];
```

### `features/customers/routes.ts`

```ts
import { Routes } from '@angular/router';
import { CustomerAnalytics } from './data-access-analytics/customer-analytics';
import { customerResolver } from './data-access-customer/customer.resolver';

export const CUSTOMERS_ROUTES: Routes = [
  {
    path: '',
    providers: [CustomerAnalytics],
    children: [
      {
        path: '',
        loadChildren: () => import('./feat-customer-list/customer-list.routes').then(m => m.CUSTOMER_LIST_ROUTES),
      },
      {
        path: 'new',
        loadChildren: () => import('./feat-customer-create/customer-create.routes').then(m => m.CUSTOMER_CREATE_ROUTES),
      },
      {
        path: ':customerId',
        loadComponent: () => import('./feat-customer-layout/customer-layout.component').then(m => m.CustomerLayoutComponent),
        resolve: { customer: customerResolver },
        children: [
          { path: '', pathMatch: 'full', redirectTo: 'overview' },
          {
            path: 'overview',
            loadChildren: () => import('./feat-customer-overview/customer-overview.routes').then(m => m.CUSTOMER_OVERVIEW_ROUTES),
          },
          {
            path: 'contacts',
            loadChildren: () => import('./feat-contact-list/contact-list.routes').then(m => m.CONTACT_LIST_ROUTES),
          },
          {
            path: 'contacts/:contactId',
            loadChildren: () => import('./feat-contact-detail/contact-detail.routes').then(m => m.CONTACT_DETAIL_ROUTES),
          },
          {
            path: 'contacts/:contactId/edit',
            loadChildren: () => import('./feat-contact-edit/contact-edit.routes').then(m => m.CONTACT_EDIT_ROUTES),
          },
          // Mounted from billing. Billing owns this code.
          {
            path: 'invoices',
            loadChildren: () => import('../billing/routes').then(m => m.CUSTOMER_INVOICES_ROUTES),
          },
        ],
      },
    ],
  },
];
```

### `features/customers/feat-contact-edit/contact-edit.routes.ts`

```ts
import { Routes } from '@angular/router';
import { ContactEditComponent } from './contact-edit.component';
import { contactEditGuard } from './contact-edit.guard';

export const CONTACT_EDIT_ROUTES: Routes = [
  { path: '', component: ContactEditComponent, canDeactivate: [contactEditGuard] },
];
```

### Angular-style paths

In an Angular-style workspace, drop the `feat-` prefix and put the other types in their group folders:

| Nx style | Angular style |
|---|---|
| `./feat-contact-edit/contact-edit.routes` | `./contact-edit/contact-edit.routes` |
| `./data-access-customer/customer.resolver` | `./data-access/customer/customer.resolver` |
| `./features/errors/feat-not-found/not-found.routes` | `./features/errors/not-found/not-found.routes` |

## Routes mounted from another domain

When a page that domain B owns appears under a URL of domain A:

1. Domain B's `routes.ts` exports a second constant for the mount, such as `CUSTOMER_INVOICES_ROUTES`. It uses B's own feat folders.
2. Domain A's `routes.ts` mounts it with `loadChildren: () => import('../<b>/routes')`. This lazy import is the only allowed link between domains. No component, service or type crosses the boundary.
3. B's pages read A's route parameters, such as `customerId`, through route inputs. Enable `withRouterConfig({ paramsInheritanceStrategy: 'always' })` and `withComponentInputBinding()` in `app.config.ts`. Model the parameter as an optional input, because the same page can also appear under B's own URL without it.

```ts
// features/billing/routes.ts
import { Routes } from '@angular/router';

const invoiceList = () => import('./feat-invoice-list/invoice-list.routes').then(m => m.INVOICE_LIST_ROUTES);
const invoiceDetail = () => import('./feat-invoice-detail/invoice-detail.routes').then(m => m.INVOICE_DETAIL_ROUTES);

// /billing/...
export const BILLING_ROUTES: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'invoices' },
  { path: 'invoices', loadChildren: invoiceList },
  { path: 'invoices/:invoiceId', loadChildren: invoiceDetail },
];

// /customers/:customerId/invoices/...
export const CUSTOMER_INVOICES_ROUTES: Routes = [
  { path: '', loadChildren: invoiceList },
  { path: ':invoiceId', loadChildren: invoiceDetail },
];
```

## Deciding for a new URL segment

| The new segment is... | Action |
|---|---|
| A new page in the same domain | Create a page feat folder, and add one route in the domain's `routes.ts` |
| A group of pages that share a frame, such as tabs | Create a layout feat folder, and attach the pages as `children` |
| A page that another domain owns | Mount that domain's routes with `loadChildren` |
| A different step of the same page, such as a wizard step | Keep it in the page's `<page>.routes.ts` when the steps share state and code. Otherwise, create a page folder for each step. |
