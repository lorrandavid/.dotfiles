# File names

Angular 20 changed the file names that `ng generate` creates. Before you name a file, find the project's convention. Use the first source in this list that gives an answer:

1. **Workspace settings.** Read the `schematics` settings in `angular.json`. Settings such as `"type": "component"` or `"typeSeparator": "."` keep the names from before Angular 20. `ng update` to Angular 20 adds these settings to existing projects.
2. **Existing files.** If the project already has files of the same kind, use their form. For example, if the components are named `*.component.ts`, name the new component the same way.
3. **Angular version.** Read the major version of `@angular/core` in `package.json`. For version 20 or later, use the Angular 20 names. For an earlier version, use the names from before Angular 20.

If the settings and the existing files do not agree, ask the user. Do not rename existing files.

| Kind | Angular 20 and later | Before Angular 20 |
|---|---|---|
| Component | `contact-edit.ts\|html\|scss`, class `ContactEdit` | `contact-edit.component.ts\|html\|scss`, class `ContactEditComponent` |
| Directive | `highlight.ts`, class `Highlight` | `highlight.directive.ts`, class `HighlightDirective` |
| Service | `customer-api.ts`, class `CustomerApi` | `customer-api.service.ts`, class `CustomerApiService` |
| Pipe | `date-format-pipe.ts`, class `DateFormatPipe` | `date-format.pipe.ts`, class `DateFormatPipe` |
| Guard | `contact-edit-guard.ts`, function `contactEditGuard` | `contact-edit.guard.ts`, function `contactEditGuard` |
| Resolver | `customer-resolver.ts`, function `customerResolver` | `customer.resolver.ts`, function `customerResolver` |
| Interceptor | `auth-interceptor.ts`, function `authInterceptor` | `auth.interceptor.ts`, function `authInterceptor` |
| Spec | `contact-edit.spec.ts` | `contact-edit.component.spec.ts` |
| Routes | `contact-edit.routes.ts` | `contact-edit.routes.ts` |

- For a kind that `ng generate` does not create, such as a store, a facade or an adapter, use the same separator as the guards: `customer-store.ts` in Angular 20 and later, `customer.store.ts` before.
- Without a suffix, a class name must still say what the class is. If a component name is not clear, or it is the same as a type name, choose a more specific name. For example, use `CustomerCard` for a component when the util folder has a `Customer` type.
