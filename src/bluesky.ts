import type {
  BlueskyBlockedPost,
  BlueskyGetPostThreadResponse,
  BlueskyNotFoundPost,
  BlueskyThreadNode,
  BlueskyThreadViewPost,
  SortOrder,
} from './types.ts';

export const DEFAULT_API_URL: string = 'https://public.api.bsky.app';
export const DEFAULT_DEPTH: number = 6;

const AT_POST_URI_RE = /^at:\/\/([^/]+)\/app\.bsky\.feed\.post\/([^/?#]+)$/;
const WEB_POST_PATH_RE = /^\/profile\/([^/]+)\/post\/([^/]+)\/?$/;

export interface FetchPostThreadOptions {
  /** Reply nesting depth to request from the API (default: 6). */
  depth?: number;
  /** Bluesky AppView base URL (default: `https://public.api.bsky.app`). */
  apiUrl?: string;
  /** Optional AbortSignal to cancel the request. */
  signal?: AbortSignal;
}

/**
 * Converts either a Bluesky web post URL or an AT Protocol post URI into
 * a normalized `at://<actor>/app.bsky.feed.post/<rkey>` URI.
 */
export function toAtUri(input: string): string {
  const trimmed = input.trim();

  if (!trimmed) {
    throw new Error('A Bluesky post URI or URL is required.');
  }

  if (trimmed.startsWith('at://')) {
    const match = AT_POST_URI_RE.exec(trimmed);

    if (!match) {
      throw new Error(
        `Invalid AT Protocol post URI: "${trimmed}". Expected format: at://<did-or-handle>/app.bsky.feed.post/<rkey>`,
      );
    }

    return trimmed;
  }

  let parsed: URL;

  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error(
      `Invalid Bluesky URI or URL: "${trimmed}". Expected an at:// URI or https://bsky.app/profile/<handle>/post/<id> URL.`,
    );
  }

  if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
    throw new Error(
      `Unsupported URL protocol "${parsed.protocol}" in "${trimmed}".`,
    );
  }

  const match = WEB_POST_PATH_RE.exec(parsed.pathname);

  if (!match) {
    throw new Error(
      `Invalid Bluesky post URL: "${trimmed}". Expected path /profile/<handle-or-did>/post/<id>.`,
    );
  }

  const actor = decodeURIComponent(match[1]!);
  const rkey = decodeURIComponent(match[2]!);

  return `at://${actor}/app.bsky.feed.post/${rkey}`;
}

/**
 * Converts an AT Protocol post URI into a canonical `https://bsky.app` post URL.
 */
export function toBlueskyPostUrl(uri: string, handle?: string): string | null {
  const match = AT_POST_URI_RE.exec(uri.trim());

  if (!match) {
    return null;
  }

  const repo = match[1]!;
  const rkey = match[2]!;
  const actor = handle && handle !== 'handle.invalid' ? handle : repo;

  return `https://bsky.app/profile/${encodeURIComponent(actor)}/post/${encodeURIComponent(rkey)}`;
}

export function isNotFoundPost(
  node: BlueskyThreadNode | undefined | null,
): node is BlueskyNotFoundPost {
  return Boolean(
    node &&
    (node.$type === 'app.bsky.feed.defs#notFoundPost' ||
      ('notFound' in node && node.notFound === true)),
  );
}

export function isBlockedPost(
  node: BlueskyThreadNode | undefined | null,
): node is BlueskyBlockedPost {
  return Boolean(
    node &&
    (node.$type === 'app.bsky.feed.defs#blockedPost' ||
      ('blocked' in node && node.blocked === true)),
  );
}

export function isThreadViewPost(
  node: BlueskyThreadNode | undefined | null,
): node is BlueskyThreadViewPost {
  return Boolean(
    node &&
    !isNotFoundPost(node) &&
    !isBlockedPost(node) &&
    'post' in node &&
    node.post != null,
  );
}

function getTimestamp(node: BlueskyThreadViewPost): number {
  const parsed = Date.parse(node.post.record.createdAt);

  return Number.isNaN(parsed) ? 0 : parsed;
}

/**
 * Filters out deleted/blocked reply nodes and sorts visible replies.
 */
export function sortReplies(
  replies: BlueskyThreadNode[] | undefined,
  sortBy: SortOrder = 'likes',
): BlueskyThreadViewPost[] {
  if (!replies || replies.length === 0) {
    return [];
  }

  const visible = replies.filter(isThreadViewPost);

  return visible.sort((a, b) => {
    if (sortBy === 'oldest') {
      return getTimestamp(a) - getTimestamp(b);
    }

    if (sortBy === 'newest') {
      return getTimestamp(b) - getTimestamp(a);
    }

    const likeDiff = (b.post.likeCount ?? 0) - (a.post.likeCount ?? 0);

    if (likeDiff !== 0) {
      return likeDiff;
    }

    return getTimestamp(a) - getTimestamp(b);
  });
}

/**
 * Fetches a Bluesky post thread from the public AT Protocol AppView API.
 */
export async function fetchPostThread(
  uri: string,
  options: FetchPostThreadOptions = {},
): Promise<BlueskyThreadViewPost> {
  const atUri = toAtUri(uri);
  const depth = options.depth ?? DEFAULT_DEPTH;
  const baseUrl = (options.apiUrl ?? DEFAULT_API_URL).replace(/\/+$/, '');

  const params = new URLSearchParams({
    uri: atUri,
    depth: String(depth),
    parentHeight: '0',
  });

  const endpoint = `${baseUrl}/xrpc/app.bsky.feed.getPostThread?${params.toString()}`;

  const response = await fetch(endpoint, {
    headers: {
      Accept: 'application/json',
    },
    signal: options.signal,
  });

  if (!response.ok) {
    let detail = `${response.status} ${response.statusText}`.trim();

    try {
      const body = (await response.json()) as {
        error?: string;
        message?: string;
      };

      if (body.message) {
        detail = body.message;
      } else if (body.error) {
        detail = body.error;
      }
    } catch {
      // Ignore non-JSON error bodies and fall back to HTTP status.
    }

    throw new Error(`Unable to load Bluesky thread: ${detail}`);
  }

  const data = (await response.json()) as BlueskyGetPostThreadResponse;

  if (isNotFoundPost(data.thread)) {
    throw new Error('Bluesky post not found.');
  }

  if (isBlockedPost(data.thread)) {
    throw new Error('Bluesky post is blocked.');
  }

  if (!isThreadViewPost(data.thread)) {
    throw new Error('Unexpected response format from Bluesky API.');
  }

  return data.thread;
}
