<!-- ember.nvp:start -->

# bs-thread

An Ember widget, generated with [ember.nvp](https://github.com/NullVoxPopuli/ember.nvp).

## Check your work

After a change, run these scripts in this order:

1. `pnpm lint`
2. `pnpm test`
3. `pnpm build`

## Scripts

- `pnpm build`: `tsdown`
- `pnpm dev`: `vite`
- `pnpm prepack`: `tsdown`
- `pnpm start`: `tsdown --watch`
- `pnpm lint:eslint`: `eslint . --cache`
- `pnpm lint:eslint:fix`: `eslint . --fix`
- `pnpm lint`: `concurrently "pnpm:lint:*(!fix)" --names "lint:" --prefixColors auto`
- `pnpm lint:fix`: `concurrently "pnpm:lint:*:fix" --names "fix:" --prefixColors auto && pnpm format`
- `pnpm format`: `prettier --write .`
- `pnpm lint:prettier`: `prettier --check .`
- `pnpm lint:types`: `tsc --noEmit --runExternalCode`
- `pnpm test`: `vitest run`
- `pnpm test:watch`: `vitest`
- `pnpm test:ui`: `vitest --ui`

## Modern Ember

This project uses Vite and template-tag components.
Code from older Ember versions does not work here.

- The `ember` CLI is not installed, so `ember generate` and `ember serve` fail. Use the scripts above.
- Write components in `.gjs` or `.gts` files, with `<template>`. Do not add `.hbs` files.
- Import `Component` from `@glimmer/component`, not from `@ember/component`.
- Use native classes, `@tracked`, and getters. Do not use `EmberObject`, `computed`, `get`, or `set`.
- Use `{{on}}` and `{{fn}}` in templates, not `{{action}}`.
- Import `trustHTML` from `@ember/template` to mark a string as safe HTML. Do not use `htmlSafe`.

## Project layout

- `src/widget` is the root component of the widget.
- `src/mount` renders the widget into a shadow root on the host page.
  It returns `update`, to change the args, and `destroy`, to remove the widget.
- `src/index` is the public entry point.
- `dist/` is the build output, with ember bundled in. Do not edit it, because each build writes it again.
- `index.html` is a page for development only. The `dev` script serves it with Vite (`vite.config.mjs`), and reloads it when a file changes.
  To see a change in a browser, open that page. It is not published, and the build does not read it.

The shadow root isolates the styles.
Put the styles of the widget in the `<style>` element of `src/widget`.

To add an arg:

1. Add it to the `Args` of the widget's signature.
2. Give it a default value in `src/mount`.
3. Read it as an arg in the component.

## Guides

- [Templates](https://raw.githubusercontent.com/ember-learn/guides-source/t3/port-glimmer-cheatsheet-reference/guides/release/reference/templates.md): syntax, keywords, and helpers.
  In `<template>`, these are keywords and need no import: `on`, `fn`, `eq`, `not`, `and`, `or`, and the other comparison helpers in the reference.
- [Application state](https://raw.githubusercontent.com/ember-learn/guides-source/nvp/lifetimes-of-state/guides/release/application-state/index.md): where each piece of state lives.
- [Reactivity](https://raw.githubusercontent.com/NullVoxPopuli/guides-source/nvp/reactivity/guides/release/in-depth-topics/reactivity/index.md): tracked state and derived state.

## Types

- `pnpm lint:types` checks the types, templates included.
  Use it, not plain `tsc`: without `--runExternalCode`, `tsc` cannot read `.gts` and `.gjs` files.
- Imports of `.gts` and `.gjs` modules must include the extension.

## Tests (Vitest)

- Test files match `tests/**/*-test.{js,ts,gjs,gts}`. They run in headless Chrome.
- To run one file: `pnpm test tests/unit/example-test.ts`.
- To run only the tests whose names contain some text: `pnpm test -t "<text>"`.

<!-- ember.nvp:end -->
