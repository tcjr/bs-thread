import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { createCache, getValue } from '@glimmer/tracking/primitives/cache';
import {
  associateDestroyableChild,
  destroy,
  registerDestructor,
} from '@ember/destroyable';
import { on } from '@ember/modifier';

import {
  fetchPostThread,
  sortReplies,
  toAtUri,
  toBlueskyPostUrl,
} from '../bluesky.ts';
import BlueskyComment from './bluesky-comment.gts';
import BlueskyCommentsStyles from './bluesky-comments-styles.gts';

import type {
  BlueskyPostView,
  BlueskyThreadViewPost,
  CommentMeta,
  SortOrder,
} from '../types.ts';

export type { CommentMeta };

export interface BlueskyCommentsSignature {
  Args: {
    /**
     * An AT Protocol post URI (`at://did:plc:.../app.bsky.feed.post/...`)
     * or a Bluesky web post URL (`https://bsky.app/profile/<handle>/post/<id>`).
     */
    uri: string;
    /** Maximum reply depth requested from the Bluesky API (default: 6). */
    depth?: number;
    /** Sort order for replies: `'likes'` (default), `'oldest'`, or `'newest'`. */
    sortBy?: SortOrder;
    /** Override the Bluesky AppView base URL (default: `https://public.api.bsky.app`). */
    apiUrl?: string;
    /** Show the default header with stats and a "Reply on Bluesky" link (default: `true`). */
    showHeader?: boolean;
    /** Omit the built-in default `<style>` block when `true` (default: `false`). */
    unstyled?: boolean;
  };
  Blocks: {
    loading?: [];
    error?: [error: Error, retry: () => void];
    header?: [
      post: BlueskyPostView,
      postUrl: string | null,
      replyCount: number,
    ];
    empty?: [post: BlueskyPostView, postUrl: string | null];
    post?: [
      post: BlueskyPostView,
      collapsed: boolean,
      toggleCollapsed: () => void,
      meta: CommentMeta,
    ];
  };
  Element: HTMLElement;
}

class ThreadRequest {
  @tracked isLoading: boolean;
  @tracked thread: BlueskyThreadViewPost | null = null;
  @tracked error: Error | null = null;

  #controller: AbortController = new AbortController();

  constructor(uri: string, options: { depth?: number; apiUrl?: string }) {
    registerDestructor(this, () => {
      this.#controller.abort();
    });

    try {
      toAtUri(uri);
    } catch (err) {
      this.isLoading = false;
      this.error = err instanceof Error ? err : new Error(String(err));
      return;
    }

    this.isLoading = true;
    void this.#load(uri, options);
  }

  abort(): void {
    this.#controller.abort();
  }

  async #load(
    uri: string,
    options: { depth?: number; apiUrl?: string },
  ): Promise<void> {
    try {
      const thread = await fetchPostThread(uri, {
        ...options,
        signal: this.#controller.signal,
      });

      if (this.#controller.signal.aborted) {
        return;
      }

      this.thread = thread;
      this.error = null;
    } catch (err) {
      if (this.#controller.signal.aborted) {
        return;
      }

      this.error = err instanceof Error ? err : new Error(String(err));
      this.thread = null;
    } finally {
      if (!this.#controller.signal.aborted) {
        this.isLoading = false;
      }
    }
  }
}

function getPostUrl(post: BlueskyPostView): string | null {
  return toBlueskyPostUrl(post.uri, post.author.handle);
}

function getLikeCount(post: BlueskyPostView): number {
  return post.likeCount ?? 0;
}

function getRepostCount(post: BlueskyPostView): number {
  return post.repostCount ?? 0;
}

function getReplyCount(post: BlueskyPostView): number {
  return post.replyCount ?? 0;
}

export default class BlueskyComments extends Component<BlueskyCommentsSignature> {
  @tracked private retryToken: number = 0;

  #previousRequest: ThreadRequest | null = null;

  #requestCache = createCache((): ThreadRequest => {
    const { uri, depth, apiUrl } = this.args;

    // Subscribe to retryToken so calling `retry()` starts a fresh request.
    void this.retryToken;

    if (this.#previousRequest) {
      this.#previousRequest.abort();
      destroy(this.#previousRequest);
    }

    const request = new ThreadRequest(uri, { depth, apiUrl });

    associateDestroyableChild(this, request);
    this.#previousRequest = request;

    return request;
  });

  get request(): ThreadRequest {
    return getValue(this.#requestCache)!;
  }

  get sortBy(): SortOrder {
    return this.args.sortBy ?? 'likes';
  }

  get showHeader(): boolean {
    return this.args.showHeader ?? true;
  }

  get replies(): BlueskyThreadViewPost[] {
    return sortReplies(this.request.thread?.replies, this.sortBy);
  }

  retry = (): void => {
    this.retryToken += 1;
  };

  <template>
    {{#unless @unstyled}}
      <BlueskyCommentsStyles />
    {{/unless}}

    <section class="bs-thread" ...attributes>
      {{#if this.request.isLoading}}
        {{#if (has-block "loading")}}
          {{yield to="loading"}}
        {{else}}
          <div class="bs-thread__loading" role="status">
            Loading comments…
          </div>
        {{/if}}
      {{else}}
        {{#let this.request.error as |error|}}
          {{#if error}}
            {{#if (has-block "error")}}
              {{yield error this.retry to="error"}}
            {{else}}
              <div class="bs-thread__error" role="alert">
                <p>{{error.message}}</p>
                <button
                  type="button"
                  class="bs-thread__retry-btn"
                  {{on "click" this.retry}}
                >
                  Retry
                </button>
              </div>
            {{/if}}
          {{else}}
            {{#let this.request.thread as |thread|}}
              {{#if thread}}
                {{#let (getPostUrl thread.post) as |postUrl|}}
                  {{#if (has-block "header")}}
                    {{yield
                      thread.post
                      postUrl
                      this.replies.length
                      to="header"
                    }}
                  {{else if this.showHeader}}
                    <header class="bs-thread__header">
                      <div class="bs-thread__stats">
                        <span>{{getLikeCount thread.post}} likes</span>
                        <span>{{getRepostCount thread.post}} reposts</span>
                        <span>{{getReplyCount thread.post}} replies</span>
                      </div>
                      {{#if postUrl}}
                        <a
                          class="bs-thread__reply-link"
                          href={{postUrl}}
                          target="_blank"
                          rel="noopener noreferrer"
                        >
                          Reply on Bluesky
                        </a>
                      {{/if}}
                    </header>
                  {{/if}}

                  {{#if this.replies.length}}
                    <ol class="bs-thread__list">
                      {{#each this.replies as |reply|}}
                        {{#if (has-block "post")}}
                          <BlueskyComment
                            @node={{reply}}
                            @depth={{0}}
                            @sortBy={{this.sortBy}}
                          >
                            <:post as |post collapsed toggleCollapsed meta|>
                              {{yield
                                post
                                collapsed
                                toggleCollapsed
                                meta
                                to="post"
                              }}
                            </:post>
                          </BlueskyComment>
                        {{else}}
                          <BlueskyComment
                            @node={{reply}}
                            @depth={{0}}
                            @sortBy={{this.sortBy}}
                          />
                        {{/if}}
                      {{/each}}
                    </ol>
                  {{else if (has-block "empty")}}
                    {{yield thread.post postUrl to="empty"}}
                  {{else}}
                    <p class="bs-thread__empty">
                      No comments yet.
                      {{#if postUrl}}
                        <a
                          class="bs-thread__reply-link"
                          href={{postUrl}}
                          target="_blank"
                          rel="noopener noreferrer"
                        >Reply on Bluesky</a>
                        to start the conversation.
                      {{/if}}
                    </p>
                  {{/if}}
                {{/let}}
              {{/if}}
            {{/let}}
          {{/if}}
        {{/let}}
      {{/if}}
    </section>
  </template>
}
