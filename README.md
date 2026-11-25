# bs-thread

An Ember component, packaged as a widget to embed in any page, created with `ember.nvp`.
The built package contains ember, so the page that uses the widget needs nothing else.
It contains only the parts of ember that the widget imports.

## Usage

With a bundler, import `mount` and give it an element:

```js
import { mount } from "bs-thread";

let widget = mount(document.querySelector("#widget"), {
  title: "Clicks",
  step: 2,
});

widget.update({ step: 5 });
widget.destroy();
```

Without a bundler, load the global build with a `<script>` tag.
It defines `BsThread` on `window`:

```html
<div id="widget"></div>

<script src="https://unpkg.com/bs-thread/dist/index.iife.js"></script>
<script>
  BsThread.mount(document.querySelector("#widget"), { title: "Clicks" });
</script>
```

The widget renders in a shadow root,
so the styles of the host page and of the widget stay apart.

## Getting Started

### Prerequisites

- Node.js >= 24
- pnpm

### Development

To start the development server:

```sh
pnpm dev
```

It serves `index.html`, a page that mounts the widget, and reloads it when a file changes.
The page is only for development: the package does not include it.

### Building

To build the package:

```sh
pnpm build
```

## Features & Tooling

### Prettier

Code formatting is managed with [Prettier](https://prettier.io/).

- `pnpm format` - Format code
- `pnpm lint:prettier` - Check code formatting

### TypeScript

This project uses TypeScript 7 and [ember-content-mapper](https://github.com/NullVoxPopuli/ember-content-mapper) for static type checking.

- `pnpm lint:types` - Typecheck code with TypeScript
- Imports of `.gts` and `.gjs` modules must include the extension
- Editor setup: see [ember-content-mapper's editors section](https://github.com/NullVoxPopuli/ember-content-mapper#editors)

### Testing (Vitest)

Testing is configured with [Vitest](https://vitest.dev/).

- `pnpm test` - Run tests
