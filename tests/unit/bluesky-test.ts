import { describe, test, expect, vi, afterEach } from 'vitest';

import {
  fetchPostThread,
  sortReplies,
  toAtUri,
  toBlueskyPostUrl,
} from '../../src/index.ts';
import {
  jsonResponse,
  makePost,
  makeSampleThreadResponse,
  makeThreadNode,
} from '../helpers/fixtures.ts';

afterEach(() => {
  vi.restoreAllMocks();
});

describe('toAtUri', () => {
  test('accepts AT Protocol URIs with DIDs and handles', () => {
    expect(
      toAtUri('at://did:plc:abc123/app.bsky.feed.post/3n3cmdin4r22r'),
    ).toBe('at://did:plc:abc123/app.bsky.feed.post/3n3cmdin4r22r');
    expect(
      toAtUri('at://did:web:example.com/app.bsky.feed.post/3n3cmdin4r22r'),
    ).toBe('at://did:web:example.com/app.bsky.feed.post/3n3cmdin4r22r');
    expect(
      toAtUri('at://thebulwark.com/app.bsky.feed.post/3n3cmdin4r22r'),
    ).toBe('at://thebulwark.com/app.bsky.feed.post/3n3cmdin4r22r');
  });

  test('converts Bluesky web URLs with handles or DIDs', () => {
    expect(
      toAtUri('https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r'),
    ).toBe('at://thebulwark.com/app.bsky.feed.post/3n3cmdin4r22r');

    expect(
      toAtUri(
        'https://bsky.app/profile/did:plc:abc123/post/3n3cmdin4r22r/?ref=blog#top',
      ),
    ).toBe('at://did:plc:abc123/app.bsky.feed.post/3n3cmdin4r22r');

    expect(
      toAtUri(
        '  https://bsky.app/profile/did%3Aplc%3Aabc123/post/3n3cmdin4r22r  ',
      ),
    ).toBe('at://did:plc:abc123/app.bsky.feed.post/3n3cmdin4r22r');
  });

  test('throws descriptive errors for invalid inputs', () => {
    expect(() => toAtUri('')).toThrow(/required/i);
    expect(() => toAtUri('   ')).toThrow(/required/i);
    expect(() =>
      toAtUri('at://did:plc:abc/app.bsky.actor.profile/self'),
    ).toThrow(/invalid AT Protocol post URI/i);
    expect(() => toAtUri('https://bsky.app/profile/thebulwark.com')).toThrow(
      /invalid Bluesky post URL/i,
    );
    expect(() => toAtUri('not a valid uri')).toThrow(
      /invalid Bluesky URI or URL/i,
    );
    expect(() => toAtUri('javascript:alert(1)')).toThrow(
      /unsupported URL protocol/i,
    );
  });
});

describe('toBlueskyPostUrl', () => {
  test('builds a bsky.app URL preferring valid handles over DIDs', () => {
    expect(
      toBlueskyPostUrl(
        'at://did:plc:root123/app.bsky.feed.post/3n3cmdin4r22r',
        'thebulwark.com',
      ),
    ).toBe('https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r');

    expect(
      toBlueskyPostUrl(
        'at://did:plc:root123/app.bsky.feed.post/3n3cmdin4r22r',
        'handle.invalid',
      ),
    ).toBe('https://bsky.app/profile/did%3Aplc%3Aroot123/post/3n3cmdin4r22r');

    expect(toBlueskyPostUrl('invalid')).toBeNull();
  });
});

describe('sortReplies', () => {
  test('filters blocked/notFound posts and sorts by likes, oldest, or newest', () => {
    const sample = makeSampleThreadResponse();
    const replies =
      'replies' in sample.thread ? sample.thread.replies : undefined;

    const byLikes = sortReplies(replies, 'likes');

    expect(byLikes.map((r) => r.post.author.handle)).toEqual([
      'alice.bsky.social',
      'bob.bsky.social',
    ]);

    const byOldest = sortReplies(replies, 'oldest');

    expect(byOldest.map((r) => r.post.author.handle)).toEqual([
      'bob.bsky.social',
      'alice.bsky.social',
    ]);

    const byNewest = sortReplies(replies, 'newest');

    expect(byNewest.map((r) => r.post.author.handle)).toEqual([
      'alice.bsky.social',
      'bob.bsky.social',
    ]);
  });
});

describe('fetchPostThread', () => {
  test('fetches from public.api.bsky.app with normalized AT URI', async () => {
    const fetchSpy = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValue(jsonResponse(makeSampleThreadResponse()));

    const thread = await fetchPostThread(
      'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
      { depth: 4, apiUrl: 'https://custom.api.example/' },
    );

    expect(fetchSpy).toHaveBeenCalledTimes(1);
    const [url] = fetchSpy.mock.calls[0]!;

    expect(url).toBe(
      'https://custom.api.example/xrpc/app.bsky.feed.getPostThread?uri=at%3A%2F%2Fthebulwark.com%2Fapp.bsky.feed.post%2F3n3cmdin4r22r&depth=4&parentHeight=0',
    );
    expect(thread.post.author.handle).toBe('thebulwark.com');
  });

  test('throws descriptive errors for API failures, notFound, and blocked posts', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValueOnce(
      jsonResponse({ error: 'NotFound', message: 'Post not found' }, 400),
    );

    await expect(
      fetchPostThread('at://did:plc:abc/app.bsky.feed.post/missing'),
    ).rejects.toThrow(/Post not found/);

    vi.spyOn(globalThis, 'fetch').mockResolvedValueOnce(
      jsonResponse({
        thread: {
          $type: 'app.bsky.feed.defs#notFoundPost',
          uri: 'at://did:plc:abc/app.bsky.feed.post/missing',
          notFound: true,
        },
      }),
    );

    await expect(
      fetchPostThread('at://did:plc:abc/app.bsky.feed.post/missing'),
    ).rejects.toThrow(/Bluesky post not found/);

    vi.spyOn(globalThis, 'fetch').mockResolvedValueOnce(
      jsonResponse({
        thread: {
          $type: 'app.bsky.feed.defs#blockedPost',
          uri: 'at://did:plc:abc/app.bsky.feed.post/blocked',
          blocked: true,
        },
      }),
    );

    await expect(
      fetchPostThread('at://did:plc:abc/app.bsky.feed.post/blocked'),
    ).rejects.toThrow(/Bluesky post is blocked/);

    vi.spyOn(globalThis, 'fetch').mockResolvedValueOnce(
      jsonResponse({
        thread: makeThreadNode(makePost()),
      }),
    );

    const ok = await fetchPostThread('at://did:plc:abc/app.bsky.feed.post/ok');

    expect(ok.post.record.text).toBe('Hello Bluesky!');
  });
});
