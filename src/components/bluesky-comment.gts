import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';

import { sortReplies, toBlueskyPostUrl } from '../bluesky.ts';
import { parseRichText } from '../rich-text.ts';
import BlueskyPostText from './bluesky-post-text.gts';

import type {
  BlueskyEmbedExternal,
  BlueskyEmbedImage,
  BlueskyPostView,
  BlueskyThreadViewPost,
  CommentMeta,
  RichTextSegment,
  SortOrder,
} from '../types.ts';

export interface BlueskyCommentSignature {
  Args: {
    node: BlueskyThreadViewPost;
    depth?: number;
    sortBy?: SortOrder;
  };
  Blocks: {
    post?: [
      post: BlueskyPostView,
      collapsed: boolean,
      toggleCollapsed: () => void,
      meta: CommentMeta,
    ];
  };
  Element: HTMLLIElement;
}

const dateFormatter = new Intl.DateTimeFormat(undefined, {
  dateStyle: 'medium',
  timeStyle: 'short',
});

function isSafeHttpUrl(uri: string): boolean {
  try {
    const parsed = new URL(uri);

    return parsed.protocol === 'https:' || parsed.protocol === 'http:';
  } catch {
    return false;
  }
}

export default class BlueskyComment extends Component<BlueskyCommentSignature> {
  @tracked collapsed: boolean = false;

  toggleCollapsed = (): void => {
    this.collapsed = !this.collapsed;
  };

  get post(): BlueskyPostView {
    return this.args.node.post;
  }

  get depth(): number {
    return this.args.depth ?? 0;
  }

  get nextDepth(): number {
    return this.depth + 1;
  }

  get replies(): BlueskyThreadViewPost[] {
    return sortReplies(this.args.node.replies, this.args.sortBy);
  }

  get postUrl(): string | null {
    return toBlueskyPostUrl(this.post.uri, this.post.author.handle);
  }

  get authorUrl(): string {
    const actor =
      this.post.author.handle && this.post.author.handle !== 'handle.invalid'
        ? this.post.author.handle
        : this.post.author.did;

    return `https://bsky.app/profile/${encodeURIComponent(actor)}`;
  }

  get authorName(): string {
    return this.post.author.displayName || this.post.author.handle;
  }

  get authorInitial(): string {
    return (this.authorName.trim()[0] ?? '?').toUpperCase();
  }

  get segments(): RichTextSegment[] {
    return parseRichText(this.post.record.text, this.post.record.facets);
  }

  get createdAt(): Date | null {
    const timestamp = Date.parse(this.post.record.createdAt);

    return Number.isNaN(timestamp) ? null : new Date(timestamp);
  }

  get formattedDate(): string {
    if (!this.createdAt) {
      return '';
    }

    return dateFormatter.format(this.createdAt);
  }

  get embedImages(): BlueskyEmbedImage[] {
    const embed = this.post.embed;

    if (
      embed &&
      embed.$type === 'app.bsky.embed.images#view' &&
      Array.isArray(embed.images)
    ) {
      return embed.images as BlueskyEmbedImage[];
    }

    return [];
  }

  get embedExternal(): BlueskyEmbedExternal | null {
    const embed = this.post.embed;

    if (
      embed &&
      embed.$type === 'app.bsky.embed.external#view' &&
      embed.external &&
      typeof (embed.external as BlueskyEmbedExternal).uri === 'string' &&
      isSafeHttpUrl((embed.external as BlueskyEmbedExternal).uri)
    ) {
      return embed.external as BlueskyEmbedExternal;
    }

    return null;
  }

  get replyCountLabel(): string {
    const count = this.replies.length;

    return count === 1 ? '1 reply' : `${count} replies`;
  }

  get likeCount(): number {
    return this.post.likeCount ?? 0;
  }

  get repostCount(): number {
    return this.post.repostCount ?? 0;
  }

  get replyCount(): number {
    return this.post.replyCount ?? 0;
  }

  get meta(): CommentMeta {
    return {
      depth: this.depth,
      replies: this.replies,
      replyCount: this.replies.length,
      postUrl: this.postUrl,
      segments: this.segments,
      createdAt: this.createdAt,
    };
  }

  <template>
    <li
      class="bs-thread__comment"
      data-depth={{this.depth}}
      data-collapsed={{if this.collapsed "true" "false"}}
      ...attributes
    >
      {{#if (has-block "post")}}
        {{yield
          this.post
          this.collapsed
          this.toggleCollapsed
          this.meta
          to="post"
        }}
      {{else}}
        <article
          class="bs-thread__post
            {{if this.collapsed 'bs-thread__post--collapsed'}}"
        >
          <header class="bs-thread__post-header">
            <button
              type="button"
              class="bs-thread__collapse-btn"
              aria-expanded={{if this.collapsed "false" "true"}}
              aria-label={{if
                this.collapsed
                "Expand comment"
                "Collapse comment"
              }}
              {{on "click" this.toggleCollapsed}}
            >
              {{if this.collapsed "+" "−"}}
            </button>

            {{#if this.post.author.avatar}}
              <img
                class="bs-thread__avatar"
                src={{this.post.author.avatar}}
                alt={{this.authorName}}
                loading="lazy"
              />
            {{else}}
              <span class="bs-thread__avatar-fallback" aria-hidden="true">
                {{this.authorInitial}}
              </span>
            {{/if}}

            <a
              class="bs-thread__author"
              href={{this.authorUrl}}
              target="_blank"
              rel="noopener noreferrer"
            >
              {{this.authorName}}
            </a>
            <span class="bs-thread__handle">@{{this.post.author.handle}}</span>

            {{#if this.collapsed}}
              {{#if this.replies.length}}
                <span class="bs-thread__collapsed-note">
                  ({{this.replyCountLabel}}
                  collapsed)
                </span>
              {{/if}}
            {{/if}}

            {{#if this.formattedDate}}
              {{#if this.postUrl}}
                <a
                  class="bs-thread__time"
                  href={{this.postUrl}}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  <time datetime={{this.post.record.createdAt}}>
                    {{this.formattedDate}}
                  </time>
                </a>
              {{else}}
                <time
                  class="bs-thread__time"
                  datetime={{this.post.record.createdAt}}
                >
                  {{this.formattedDate}}
                </time>
              {{/if}}
            {{/if}}
          </header>

          {{#unless this.collapsed}}
            <div class="bs-thread__body">
              <BlueskyPostText @record={{this.post.record}} />

              {{#if this.embedImages.length}}
                <div class="bs-thread__images">
                  {{#each this.embedImages as |image|}}
                    <a
                      href={{image.fullsize}}
                      target="_blank"
                      rel="noopener noreferrer"
                    >
                      <img
                        class="bs-thread__image"
                        src={{image.thumb}}
                        alt={{image.alt}}
                        loading="lazy"
                      />
                    </a>
                  {{/each}}
                </div>
              {{/if}}

              {{#if this.embedExternal}}
                <a
                  class="bs-thread__external"
                  href={{this.embedExternal.uri}}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  <span class="bs-thread__external-title">
                    {{this.embedExternal.title}}
                  </span>
                  {{#if this.embedExternal.description}}
                    <span class="bs-thread__external-desc">
                      {{this.embedExternal.description}}
                    </span>
                  {{/if}}
                </a>
              {{/if}}
            </div>

            <footer class="bs-thread__post-footer">
              <span class="bs-thread__stat">{{this.likeCount}} likes</span>
              <span class="bs-thread__stat">{{this.repostCount}} reposts</span>
              <span class="bs-thread__stat">{{this.replyCount}} replies</span>
            </footer>
          {{/unless}}
        </article>
      {{/if}}

      {{#unless this.collapsed}}
        {{#if this.replies.length}}
          <ol class="bs-thread__replies">
            {{#each this.replies as |reply|}}
              {{#if (has-block "post")}}
                <BlueskyComment
                  @node={{reply}}
                  @depth={{this.nextDepth}}
                  @sortBy={{@sortBy}}
                >
                  <:post as |post collapsed toggleCollapsed meta|>
                    {{yield post collapsed toggleCollapsed meta to="post"}}
                  </:post>
                </BlueskyComment>
              {{else}}
                <BlueskyComment
                  @node={{reply}}
                  @depth={{this.nextDepth}}
                  @sortBy={{@sortBy}}
                />
              {{/if}}
            {{/each}}
          </ol>
        {{/if}}
      {{/unless}}
    </li>
  </template>
}
