# Routing

Routes connect pages. Folders do not follow the URL. A URL with five segments can map to five feature folders that sit side by side in one domain.

## Where routes live

| File | Contains |
|---|---|
| `src/app/app.routes.ts` | One lazy `loadChildren` for each domain with pages, and the not-found route. Nothing else. The root layout is in `core/layout/`, and `app.html` renders it. It is not a route. When the app has the optional composition layer, such as `products/`, it mounts each product's `routes.ts` and the domains that are not in a product journey. See [composition-layer.md](composition-layer.md). |
| `products/<product>/routes.ts` | Only in an app with the optional composition layer. The product's journey: it mounts the domains' routes in order, under the product's URLs, and provides the product's policies. It exports `<PRODUCT>_ROUTES`. |
| `features/<domain>/routes.ts` | The domain's route tree. It connects the domain's feature folders, attaches layouts, and adds domain-level providers and data resolvers. It exports `<DOMAIN>_ROUTES`. A domain with no pages has no `routes.ts`. |
| `<page>.routes.ts` in a feature folder | Optional. The routes of one page, when the page needs its own route configuration. It exports `<PAGE>_ROUTES`. |

## Load a page

By default, the domain's `routes.ts` loads the page component with `loadComponent`. The page folder has no routes file.

Give a page a `<page>.routes.ts` file only when the page needs one of these:

- A guard that only this page uses, such as an unsaved-changes guard.
- Child routes, such as the steps of a wizard that share state.
- Providers that only this page uses.

Then the domain's `routes.ts` loads the file with `loadChildren`. The guard and the providers stay in the page's lazy chunk.

When a page gets its first guard, child route or provider, create its routes file, and change `loadComponent` to `loadChildren` in the domain's `routes.ts`.

## Two kinds of feature folder

- **A page folder** shows one page or one flow. See [Load a page](#load-a-page).
- **A layout folder** has a `<router-outlet>` that shows child pages, for example a customer page with tabs. The domain's `routes.ts` loads its component with `loadComponent` and attaches the child pages as `children`. A layout folder cannot load its own children, because a feature folder does not import another feature folder.

## Guards, resolvers and providers

- Put a guard that only one page uses in that page's feature folder, and reference it from that page's `<page>.routes.ts`.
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
/dashboard
```

### `app.routes.ts`

```ts
import { Routes } from '@angular/router';

export const appRoutes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'dashboard' },
  { path: 'dashboard', loadChildren: () => import('./features/dashboard/routes').then(m => m.DASHBOARD_ROUTES) },
  { path: 'customers', loadChildren: () => import('./features/customers/routes').then(m => m.CUSTOMERS_ROUTES) },
  { path: 'billing', loadChildren: () => import('./features/billing/routes').then(m => m.BILLING_ROUTES) },
  { path: '**', loadChildren: () => import('./features/errors/routes').then(m => m.ERRORS_ROUTES) },
];
```

### `features/dashboard/routes.ts`: a domain with one page

```ts
import { Routes } from '@angular/router';

export const DASHBOARD_ROUTES: Routes = [
  { path: '', loadComponent: () => import('./home/home').then(m => m.Home) },
];
```

### `features/customers/routes.ts`: a domain with pages

```ts
import { Routes } from '@angular/router';
import { CustomerAnalytics } from './data-access/analytics/customer-analytics';
import { customerResolver } from './data-access/customer/customer-resolver';

export const CUSTOMERS_ROUTES: Routes = [
  {
    path: '',
    providers: [CustomerAnalytics],
    children: [
      { path: '', loadComponent: () => import('./customer-list/customer-list').then(m => m.CustomerList) },
      { path: 'new', loadComponent: () => import('./customer-create/customer-create').then(m => m.CustomerCreate) },
      {
        path: ':customerId',
        loadComponent: () => import('./customer-layout/customer-layout').then(m => m.CustomerLayout),
        resolve: { customer: customerResolver },
        children: [
          { path: '', pathMatch: 'full', redirectTo: 'overview' },
          { path: 'overview', loadComponent: () => import('./customer-overview/customer-overview').then(m => m.CustomerOverview) },
          { path: 'contacts', loadComponent: () => import('./contact-list/contact-list').then(m => m.ContactList) },
          { path: 'contacts/:contactId', loadComponent: () => import('./contact-detail/contact-detail').then(m => m.ContactDetail) },
          // This page has its own guard, so it has a routes file.
          {
            path: 'contacts/:contactId/edit',
            loadChildren: () => import('./contact-edit/contact-edit.routes').then(m => m.CONTACT_EDIT_ROUTES),
          },
          // Mounted from billing. Billing owns this code.
          { path: 'invoices', loadChildren: () => import('../billing/routes').then(m => m.CUSTOMER_INVOICES_ROUTES) },
        ],
      },
    ],
  },
];
```

### `features/customers/contact-edit/contact-edit.routes.ts`

```ts
import { Routes } from '@angular/router';
import { ContactEdit } from './contact-edit';
import { contactEditGuard } from './contact-edit-guard';

export const CONTACT_EDIT_ROUTES: Routes = [
  { path: '', component: ContactEdit, canDeactivate: [contactEditGuard] },
];
```

## Routes mounted from another domain

When a page that domain B owns appears under a URL of domain A:

1. Domain B's `routes.ts` exports a second constant for the mount, such as `CUSTOMER_INVOICES_ROUTES`. It uses B's own feature folders.
2. Domain A's `routes.ts` mounts it with a lazy `loadChildren`. This lazy import is the only link between domains for pages. No page crosses the boundary through `index.ts`.
3. B's pages read A's route parameters, such as `customerId`, through route inputs. Enable `withRouterConfig({ paramsInheritanceStrategy: 'always' })` and `withComponentInputBinding()` in `app.config.ts`. Model the parameter as an optional input, because the same page can also appear under B's own URL without it.

```ts
// features/billing/routes.ts
import { Routes } from '@angular/router';

const invoiceList = () => import('./invoice-list/invoice-list').then(m => m.InvoiceList);
const invoiceDetail = () => import('./invoice-detail/invoice-detail').then(m => m.InvoiceDetail);

// /billing/...
export const BILLING_ROUTES: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'invoices' },
  { path: 'invoices', loadComponent: invoiceList },
  { path: 'invoices/:invoiceId', loadComponent: invoiceDetail },
];

// /customers/:customerId/invoices/...
export const CUSTOMER_INVOICES_ROUTES: Routes = [
  { path: '', loadComponent: invoiceList },
  { path: ':invoiceId', loadComponent: invoiceDetail },
];
```

## Deciding for a new URL segment

| The new segment is... | Action |
|---|---|
| A new page in the same domain | Create a page folder, and add one `loadComponent` route in the domain's `routes.ts` |
| A new page with its own guard, child routes or providers | Create a page folder with a `<page>.routes.ts` file, and add one `loadChildren` route in the domain's `routes.ts` |
| A group of pages that share a frame, such as tabs | Create a layout folder, and attach the pages as `children` |
| A page that another domain owns | Mount that domain's routes with `loadChildren` |
| A tab that shows a widget domain, such as comments | Mount that domain's routes with `loadChildren`, or show its widget in a `@defer` block. See [Provider domains](../SKILL.md#provider-domains). |
| A different step of the same page, such as a wizard step | Keep it in the page's `<page>.routes.ts` when the steps share state and code. Otherwise, create a page folder for each step. |
