import type { TOC } from '@ember/component/template-only';

export interface BlueskyCommentsStylesSignature {
  Args: Record<string, never>;
}

const BlueskyCommentsStyles: TOC<BlueskyCommentsStylesSignature> = <template>
  <style>
    :where(.bs-thread) {
      --bs-thread-border: #d0d7de;
      --bs-thread-muted: #59636e;
      --bs-thread-accent: #0085ff;
      --bs-thread-bg-subtle: #f6f8fa;
      font-family:
        system-ui,
        -apple-system,
        sans-serif;
      line-height: 1.5;
    }

    :where(.bs-thread__header) {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 0.75rem;
      padding-bottom: 0.75rem;
      margin-bottom: 0.75rem;
      border-bottom: 1px solid var(--bs-thread-border);
    }

    :where(.bs-thread__stats) {
      display: flex;
      gap: 0.75rem;
      font-size: 0.875rem;
      color: var(--bs-thread-muted);
    }

    :where(.bs-thread__reply-link),
    :where(.bs-thread__link) {
      color: var(--bs-thread-accent);
      text-decoration: none;
    }

    :where(.bs-thread__reply-link:hover),
    :where(.bs-thread__link:hover) {
      text-decoration: underline;
    }

    :where(.bs-thread__list),
    :where(.bs-thread__replies) {
      list-style: none;
      margin: 0;
      padding: 0;
    }

    :where(.bs-thread__replies) {
      margin-top: 0.5rem;
      margin-left: 0.75rem;
      padding-left: 1rem;
      border-left: 2px solid var(--bs-thread-border);
    }

    :where(.bs-thread__comment) {
      margin-bottom: 0.75rem;
    }

    :where(.bs-thread__comment:last-child) {
      margin-bottom: 0;
    }

    :where(.bs-thread__post) {
      padding: 0.5rem 0;
    }

    :where(.bs-thread__post-header) {
      display: flex;
      align-items: center;
      gap: 0.5rem;
      font-size: 0.875rem;
    }

    :where(.bs-thread__collapse-btn) {
      background: transparent;
      border: 1px solid var(--bs-thread-border);
      border-radius: 0.25rem;
      color: var(--bs-thread-muted);
      cursor: pointer;
      font: inherit;
      font-size: 0.75rem;
      line-height: 1;
      padding: 0.15rem 0.35rem;
    }

    :where(.bs-thread__avatar) {
      width: 1.75rem;
      height: 1.75rem;
      border-radius: 9999px;
      object-fit: cover;
      flex-shrink: 0;
    }

    :where(.bs-thread__avatar-fallback) {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 1.75rem;
      height: 1.75rem;
      border-radius: 9999px;
      background: var(--bs-thread-bg-subtle);
      color: var(--bs-thread-muted);
      font-size: 0.75rem;
      font-weight: 600;
      flex-shrink: 0;
    }

    :where(.bs-thread__author) {
      color: inherit;
      font-weight: 600;
      text-decoration: none;
    }

    :where(.bs-thread__author:hover) {
      text-decoration: underline;
    }

    :where(.bs-thread__handle),
    :where(.bs-thread__time),
    :where(.bs-thread__collapsed-note) {
      color: var(--bs-thread-muted);
      font-weight: 400;
    }

    :where(.bs-thread__time) {
      text-decoration: none;
      margin-left: auto;
      font-size: 0.8125rem;
    }

    :where(.bs-thread__time:hover) {
      text-decoration: underline;
    }

    :where(.bs-thread__text) {
      margin: 0.375rem 0 0.5rem;
      white-space: pre-wrap;
      word-break: break-word;
    }

    :where(.bs-thread__images) {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(120px, 1fr));
      gap: 0.5rem;
      margin: 0.5rem 0;
    }

    :where(.bs-thread__image) {
      max-width: 100%;
      max-height: 16rem;
      border-radius: 0.375rem;
      object-fit: cover;
    }

    :where(.bs-thread__external) {
      display: block;
      padding: 0.5rem 0.75rem;
      margin: 0.5rem 0;
      border: 1px solid var(--bs-thread-border);
      border-radius: 0.375rem;
      color: inherit;
      text-decoration: none;
    }

    :where(.bs-thread__external-title) {
      display: block;
      font-weight: 600;
      font-size: 0.875rem;
    }

    :where(.bs-thread__external-desc) {
      display: block;
      font-size: 0.8125rem;
      color: var(--bs-thread-muted);
    }

    :where(.bs-thread__post-footer) {
      display: flex;
      gap: 0.75rem;
      font-size: 0.8125rem;
      color: var(--bs-thread-muted);
    }

    :where(.bs-thread__loading),
    :where(.bs-thread__empty),
    :where(.bs-thread__error) {
      padding: 0.75rem 0;
      color: var(--bs-thread-muted);
      font-size: 0.875rem;
    }

    :where(.bs-thread__retry-btn) {
      margin-top: 0.5rem;
      padding: 0.25rem 0.75rem;
      border: 1px solid var(--bs-thread-border);
      border-radius: 0.375rem;
      background: transparent;
      color: inherit;
      cursor: pointer;
      font: inherit;
    }
  </style>
</template>;

export default BlueskyCommentsStyles;
