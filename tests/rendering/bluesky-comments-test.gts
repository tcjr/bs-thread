import { describe, test, expect, vi, afterEach } from 'vitest';
import { renderComponent, renderSettled } from '@ember/renderer';
import { trackedObject } from '@ember/reactive/collections';
import { on } from '@ember/modifier';

import {
  BlueskyComments,
  BlueskyPostText,
  type SortOrder,
} from '../../src/index.ts';
import {
  jsonResponse,
  makePost,
  makeSampleThreadResponse,
  makeThreadNode,
} from '../helpers/fixtures.ts';

interface RenderContext {
  element: HTMLDivElement;
  find: (selector: string) => Element | null;
  findAll: (selector: string) => Element[];
  click: (target: string | Element) => Promise<void>;
  [Symbol.asyncDispose]: () => Promise<void>;
}

async function renderTemplate(component: object): Promise<RenderContext> {
  const element = document.createElement('div');

  document.body.appendChild(element);

  const rendered = renderComponent(component, {
    into: element,
    owner: {},
  });

  await renderSettled();

  return {
    element,
    find(selector: string) {
      return element.querySelector(selector);
    },
    findAll(selector: string) {
      return Array.from(element.querySelectorAll(selector));
    },
    async click(target: string | Element) {
      const el =
        typeof target === 'string' ? element.querySelector(target) : target;

      if (!el) {
        const label = typeof target === 'string' ? target : target.tagName;

        throw new Error(`Element not found: ${label}`);
      }

      (el as HTMLElement).click();
      await renderSettled();
    },
    async [Symbol.asyncDispose]() {
      rendered.destroy();
      await renderSettled();
      element.remove();
    },
  };
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('BlueskyComments (Ember component)', () => {
  test('shows loading state then renders header and nested replies from a bsky.app URL', async () => {
    let resolveFetch!: (value: Response) => void;
    const pending = new Promise<Response>((resolve) => {
      resolveFetch = resolve;
    });

    const fetchSpy = vi.spyOn(globalThis, 'fetch').mockReturnValue(pending);

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
        />
      </template>,
    );

    expect(ctx.find('.bs-thread__loading')?.textContent).toContain(
      'Loading comments',
    );
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    expect(fetchSpy.mock.calls[0]![0]).toContain(
      'uri=at%3A%2F%2Fthebulwark.com%2Fapp.bsky.feed.post%2F3n3cmdin4r22r',
    );

    resolveFetch(jsonResponse(makeSampleThreadResponse()));

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__list')).toBeTruthy();
    });

    // Header stats + Reply on Bluesky link
    expect(ctx.find('.bs-thread__header')?.textContent).toContain('42 likes');
    expect(ctx.find('.bs-thread__reply-link')?.getAttribute('href')).toBe(
      'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    );

    // Filtered out notFoundPost and blockedPost; sorted by likes descending
    const topComments = ctx.findAll('.bs-thread__list > .bs-thread__comment');

    expect(topComments).toHaveLength(2);
    expect(topComments[0]!.textContent).toContain('Alice');
    expect(topComments[0]!.textContent).toContain(
      'First comment with more likes',
    );
    expect(topComments[0]!.textContent).toContain('Nested reply to Alice');
    expect(topComments[1]!.textContent).toContain('Bob');
  });

  test('accepts an AT Protocol URI directly', async () => {
    const fetchSpy = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValue(jsonResponse(makeSampleThreadResponse()));

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="at://did:plc:root123/app.bsky.feed.post/3n3cmdin4r22r"
        />
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__list')).toBeTruthy();
    });

    expect(fetchSpy.mock.calls[0]![0]).toContain(
      'uri=at%3A%2F%2Fdid%3Aplc%3Aroot123%2Fapp.bsky.feed.post%2F3n3cmdin4r22r',
    );
  });

  test('collapses and expands a comment and its nested replies', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse(makeSampleThreadResponse()),
    );

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
        />
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__replies')).toBeTruthy();
    });

    const firstComment = ctx.find('.bs-thread__list > .bs-thread__comment')!;
    const toggleBtn = firstComment.querySelector(
      '.bs-thread__collapse-btn',
    ) as HTMLButtonElement;

    expect(toggleBtn.getAttribute('aria-expanded')).toBe('true');
    expect(firstComment.textContent).toContain('Nested reply to Alice');

    await ctx.click(toggleBtn);

    expect(toggleBtn.getAttribute('aria-expanded')).toBe('false');
    expect(firstComment.textContent).not.toContain('Nested reply to Alice');
    expect(firstComment.textContent?.replace(/\s+/g, ' ')).toContain(
      '1 reply collapsed',
    );

    await ctx.click(toggleBtn);

    expect(toggleBtn.getAttribute('aria-expanded')).toBe('true');
    expect(firstComment.textContent).toContain('Nested reply to Alice');
  });

  test('supports reactive @sortBy, @showHeader, and @unstyled args', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse(makeSampleThreadResponse()),
    );

    const state = trackedObject<{ sortBy: SortOrder }>({ sortBy: 'likes' });

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
          @sortBy={{state.sortBy}}
          @showHeader={{false}}
          @unstyled={{true}}
        />
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__list')).toBeTruthy();
    });

    expect(ctx.find('style')).toBeNull();
    expect(ctx.find('.bs-thread__header')).toBeNull();

    const firstAuthor = () =>
      ctx
        .find('.bs-thread__list > .bs-thread__comment .bs-thread__author')
        ?.textContent?.trim();

    expect(firstAuthor()).toBe('Alice');

    state.sortBy = 'oldest';

    await vi.waitFor(() => {
      expect(firstAuthor()).toBe('Bob');
    });
  });

  test('renders rich text facets and image/external embeds', async () => {
    const richReply = makePost({
      did: 'did:plc:rich',
      handle: 'rich.bsky.social',
      displayName: 'Rich Author',
      rkey: 'rich-post',
      record: {
        $type: 'app.bsky.feed.post',
        text: 'See https://emberjs.com with @alice.bsky.social #ember',
        createdAt: '2026-01-15T12:00:00.000Z',
        facets: [
          {
            index: { byteStart: 4, byteEnd: 23 },
            features: [
              {
                $type: 'app.bsky.richtext.facet#link',
                uri: 'https://emberjs.com',
              },
            ],
          },
          {
            index: { byteStart: 29, byteEnd: 47 },
            features: [
              {
                $type: 'app.bsky.richtext.facet#mention',
                did: 'did:plc:alice',
              },
            ],
          },
          {
            index: { byteStart: 48, byteEnd: 54 },
            features: [
              {
                $type: 'app.bsky.richtext.facet#tag',
                tag: 'ember',
              },
            ],
          },
        ],
      },
      embed: {
        $type: 'app.bsky.embed.images#view',
        images: [
          {
            thumb: 'https://example.com/thumb.jpg',
            fullsize: 'https://example.com/full.jpg',
            alt: 'Sample chart',
          },
        ],
      },
    });

    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse({
        thread: makeThreadNode(makePost(), [makeThreadNode(richReply)]),
      }),
    );

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments @uri="at://did:plc:root/app.bsky.feed.post/rich" />
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__link--link')).toBeTruthy();
    });

    expect(ctx.find('.bs-thread__link--link')?.getAttribute('href')).toBe(
      'https://emberjs.com',
    );
    expect(ctx.find('.bs-thread__link--mention')?.getAttribute('href')).toBe(
      'https://bsky.app/profile/did%3Aplc%3Aalice',
    );
    expect(ctx.find('.bs-thread__link--tag')?.getAttribute('href')).toBe(
      'https://bsky.app/hashtag/ember',
    );
    expect(ctx.find('.bs-thread__image')?.getAttribute('alt')).toBe(
      'Sample chart',
    );
  });

  test('renders custom <:loading>, <:header>, and <:post> named blocks recursively', async () => {
    let resolveFetch!: (value: Response) => void;
    const pending = new Promise<Response>((resolve) => {
      resolveFetch = resolve;
    });

    vi.spyOn(globalThis, 'fetch').mockReturnValue(pending);

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
        >
          <:loading>
            <div class="custom-loading">Fetching Bluesky thread...</div>
          </:loading>

          <:header as |post postUrl replyCount|>
            <div class="custom-header">
              <span>{{post.author.displayName}}</span>
              <span class="custom-count">{{replyCount}}</span>
              <a class="custom-header-link" href={{postUrl}}>Open</a>
            </div>
          </:header>

          <:post as |post collapsed toggleCollapsed meta|>
            <div
              class="custom-post {{if collapsed 'collapsed' 'open'}}"
              data-depth={{meta.depth}}
            >
              <button
                type="button"
                class="custom-toggle"
                {{on "click" toggleCollapsed}}
              >
                Toggle
              </button>
              <h3>{{post.author.displayName}}</h3>
              <BlueskyPostText @record={{post.record}} />
            </div>
          </:post>
        </BlueskyComments>
      </template>,
    );

    expect(ctx.find('.custom-loading')?.textContent).toBe(
      'Fetching Bluesky thread...',
    );

    resolveFetch(jsonResponse(makeSampleThreadResponse()));

    await vi.waitFor(() => {
      expect(ctx.find('.custom-header')).toBeTruthy();
    });

    expect(ctx.find('.custom-header')?.textContent).toContain('The Bulwark');
    expect(ctx.find('.custom-count')?.textContent).toBe('2');
    expect(ctx.find('.custom-header-link')?.getAttribute('href')).toBe(
      'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    );

    // Top-level and nested replies both use <:post>
    const customPosts = ctx.findAll('.custom-post');

    expect(customPosts).toHaveLength(3);
    expect(customPosts[0]!.getAttribute('data-depth')).toBe('0');
    expect(customPosts[1]!.getAttribute('data-depth')).toBe('1');
    expect(customPosts[1]!.textContent).toContain('Carol');

    // Clicking toggleCollapsed marks the custom post collapsed and hides nested replies
    const firstToggle = customPosts[0]!.querySelector(
      '.custom-toggle',
    ) as HTMLButtonElement;

    await ctx.click(firstToggle);

    expect(customPosts[0]!.classList.contains('collapsed')).toBe(true);
    expect(ctx.findAll('.custom-post')).toHaveLength(2);

    // Expanding again restores nested replies
    await ctx.click(firstToggle);

    expect(customPosts[0]!.classList.contains('open')).toBe(true);
    expect(ctx.findAll('.custom-post')).toHaveLength(3);
  });

  test('renders <:empty> block when there are no replies', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse({
        thread: makeThreadNode(
          makePost({ handle: 'thebulwark.com', rkey: 'empty1' }),
          [],
        ),
      }),
    );

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/empty1"
        >
          <:empty as |post postUrl|>
            <div class="custom-empty">
              No replies yet for
              {{post.author.handle}}
              ({{postUrl}})
            </div>
          </:empty>
        </BlueskyComments>
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.custom-empty')).toBeTruthy();
    });

    expect(
      ctx.find('.custom-empty')?.textContent?.replace(/\s+/g, ' ').trim(),
    ).toContain('No replies yet for thebulwark.com');
  });

  test('renders <:error> block and recovers when retry is called', async () => {
    const fetchSpy = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValueOnce(
        jsonResponse(
          { error: 'UpstreamError', message: 'Temporary outage' },
          503,
        ),
      )
      .mockResolvedValueOnce(jsonResponse(makeSampleThreadResponse()));

    await using ctx = await renderTemplate(
      <template>
        <BlueskyComments
          @uri="https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r"
        >
          <:error as |error retry|>
            <div class="custom-error">
              <p>{{error.message}}</p>
              <button type="button" class="custom-retry" {{on "click" retry}}>
                Try again
              </button>
            </div>
          </:error>
        </BlueskyComments>
      </template>,
    );

    await vi.waitFor(() => {
      expect(ctx.find('.custom-error')).toBeTruthy();
    });

    expect(ctx.find('.custom-error')?.textContent).toContain(
      'Temporary outage',
    );

    await ctx.click('.custom-retry');

    await vi.waitFor(() => {
      expect(ctx.find('.bs-thread__list')).toBeTruthy();
    });

    expect(fetchSpy).toHaveBeenCalledTimes(2);
  });

  test('re-fetches and aborts previous request when @uri changes', async () => {
    const signals: AbortSignal[] = [];

    vi.spyOn(globalThis, 'fetch').mockImplementation((_url, init) => {
      if (init?.signal) {
        signals.push(init.signal);
      }

      if (signals.length === 1) {
        return new Promise<Response>(() => {
          // Never resolves — simulates an in-flight slow request
        });
      }

      return Promise.resolve(
        jsonResponse({
          thread: makeThreadNode(
            makePost({ handle: 'second.bsky.social', rkey: 'second' }),
            [
              makeThreadNode(
                makePost({
                  handle: 'replier.bsky.social',
                  displayName: 'Replier Two',
                  text: 'Loaded second thread',
                }),
              ),
            ],
          ),
        }),
      );
    });

    const state = trackedObject({
      uri: 'https://bsky.app/profile/first.bsky.social/post/first',
    });

    await using ctx = await renderTemplate(
      <template><BlueskyComments @uri={{state.uri}} /></template>,
    );

    expect(signals).toHaveLength(1);
    expect(signals[0]!.aborted).toBe(false);

    state.uri = 'https://bsky.app/profile/second.bsky.social/post/second';

    await vi.waitFor(() => {
      expect(ctx.element.textContent).toContain('Loaded second thread');
    });

    expect(signals).toHaveLength(2);
    expect(signals[0]!.aborted).toBe(true);
    expect(signals[1]!.aborted).toBe(false);
  });
});
