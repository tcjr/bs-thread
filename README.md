# bs-thread

Embed Bluesky comment threads in an Ember application — or on any website as a standalone Shadow DOM widget.

## Ember Usage

Import `BlueskyComments` and pass either a Bluesky web URL or an AT Protocol URI as `@uri`:

```gts
import { BlueskyComments } from "bs-thread";

<template>
  <BlueskyComments
    @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
  />
</template>
```

AT Protocol URIs work identically:

```gts
<BlueskyComments @uri="at://did:plc:user/app.bsky.feed.post/threadid" />
```

### Customizing with Named Blocks

Use Ember named blocks to customize any part of the thread UI while keeping data fetching, reply sorting, recursive nesting, and collapse state managed for you:

```gts
import { on } from "@ember/modifier";
import { BlueskyComments, BlueskyPostText } from "bs-thread";

<template>
  <BlueskyComments
    @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
  >
    <:loading>
      <div>Loading comments...</div>
    </:loading>

    <:error as |error retry|>
      <div>
        <p>{{error.message}}</p>
        <button type="button" {{on "click" retry}}>Retry</button>
      </div>
    </:error>

    <:header as |post postUrl replyCount|>
      <header>
        <strong>{{replyCount}} comments</strong>
        {{#if postUrl}}
          <a href={{postUrl}} target="_blank" rel="noopener noreferrer">
            Reply on Bluesky
          </a>
        {{/if}}
      </header>
    </:header>

    <:empty as |post postUrl|>
      <p>No comments yet.</p>
    </:empty>

    <:post as |post collapsed toggleCollapsed meta|>
      <div class={{if collapsed "collapsed" "open"}}>
        <button type="button" {{on "click" toggleCollapsed}}>
          {{if collapsed "Expand" "Collapse"}}
        </button>
        {{#if post.author.avatar}}
          <img src={{post.author.avatar}} alt={{post.author.displayName}} />
        {{/if}}
        <div class="content">
          <h3>{{post.author.displayName}}</h3>
          <BlueskyPostText @record={{post.record}} />
        </div>
      </div>
    </:post>
  </BlueskyComments>
</template>
```

#### Named Blocks

| Block        | Yielded Params                                                                                    | Description                                                                                                         |
| ------------ | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `<:loading>` | —                                                                                                 | Rendered while the thread is loading.                                                                               |
| `<:error>`   | `error: Error`, `retry: () => void`                                                               | Rendered if `@uri` is invalid or fetching fails.                                                                    |
| `<:header>`  | `post: BlueskyPostView`, `postUrl: string \| null`, `replyCount: number`                          | Rendered above the comments list once loaded.                                                                       |
| `<:empty>`   | `post: BlueskyPostView`, `postUrl: string \| null`                                                | Rendered when the thread has no visible replies.                                                                    |
| `<:post>`    | `post: BlueskyPostView`, `collapsed: boolean`, `toggleCollapsed: () => void`, `meta: CommentMeta` | Rendered for each comment at every nesting depth; nested replies automatically collapse when `collapsed` is `true`. |

#### Arguments

| Arg           | Type                              | Default                         | Description                                                       |
| ------------- | --------------------------------- | ------------------------------- | ----------------------------------------------------------------- |
| `@uri`        | `string`                          | _(required)_                    | AT Protocol post URI or Bluesky web post URL.                     |
| `@depth`      | `number`                          | `6`                             | Reply nesting depth requested from `app.bsky.feed.getPostThread`. |
| `@sortBy`     | `'likes' \| 'oldest' \| 'newest'` | `'likes'`                       | Sort order for replies.                                           |
| `@apiUrl`     | `string`                          | `'https://public.api.bsky.app'` | Override the Bluesky AppView base URL.                            |
| `@showHeader` | `boolean`                         | `true`                          | Toggle the default header (ignored when `<:header>` is provided). |
| `@unstyled`   | `boolean`                         | `false`                         | Omit the built-in zero-specificity default `<style>` block.       |

## Standalone Widget Usage

The built package bundles only the parts of Ember it uses, so it can also be embedded on any non-Ember page inside a Shadow DOM root.

With a bundler:

```js
import { mount } from "bs-thread";

const widget = mount(document.querySelector("#comments"), {
  uri: "https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r",
});

widget.update({ sortBy: "newest" });
widget.destroy();
```

Without a bundler, load the global IIFE build with a `<script>` tag (`window.BsThread`):

```html
<div id="comments"></div>

<script src="https://unpkg.com/bs-thread/dist/index.iife.js"></script>
<script>
  BsThread.mount(document.querySelector("#comments"), {
    uri: "https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r",
  });
</script>
```

## Development

### Prerequisites

- Node.js >= 24
- pnpm

### Scripts

- `pnpm dev` — Start Vite dev server serving `index.html`
- `pnpm lint` — Run ESLint, Prettier, and TypeScript checks
- `pnpm test` — Run unit and browser rendering tests in Vitest
- `pnpm build` — Build ESM, IIFE, and type declarations into `dist/`
