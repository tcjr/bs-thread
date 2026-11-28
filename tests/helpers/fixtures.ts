import type {
  BlueskyGetPostThreadResponse,
  BlueskyPostView,
  BlueskyThreadNode,
  BlueskyThreadViewPost,
} from '../../src/types.ts';

export function makePost(
  overrides: Partial<BlueskyPostView> & {
    text?: string;
    createdAt?: string;
    handle?: string;
    displayName?: string;
    did?: string;
    avatar?: string;
    rkey?: string;
  } = {},
): BlueskyPostView {
  const did = overrides.did ?? 'did:plc:author123';
  const rkey = overrides.rkey ?? '3n3cmdin4r22r';
  const handle = overrides.handle ?? 'author.bsky.social';

  return {
    uri: overrides.uri ?? `at://${did}/app.bsky.feed.post/${rkey}`,
    cid: overrides.cid ?? `bafyreicid-${rkey}`,
    author: overrides.author ?? {
      did,
      handle,
      displayName: overrides.displayName ?? 'Sample Author',
      avatar: overrides.avatar,
    },
    record: overrides.record ?? {
      $type: 'app.bsky.feed.post',
      text: overrides.text ?? 'Hello Bluesky!',
      createdAt: overrides.createdAt ?? '2026-01-15T12:00:00.000Z',
    },
    embed: overrides.embed,
    likeCount: overrides.likeCount ?? 0,
    repostCount: overrides.repostCount ?? 0,
    replyCount: overrides.replyCount ?? 0,
    indexedAt: overrides.indexedAt ?? '2026-01-15T12:00:01.000Z',
  };
}

export function makeThreadNode(
  post: BlueskyPostView,
  replies: BlueskyThreadNode[] = [],
): BlueskyThreadViewPost {
  return {
    $type: 'app.bsky.feed.defs#threadViewPost',
    post,
    replies,
  };
}

export function makeSampleThreadResponse(): BlueskyGetPostThreadResponse {
  const rootPost = makePost({
    did: 'did:plc:root123',
    handle: 'thebulwark.com',
    displayName: 'The Bulwark',
    rkey: '3n3cmdin4r22r',
    text: 'Original article thread post',
    likeCount: 42,
    repostCount: 10,
    replyCount: 3,
    createdAt: '2026-01-15T10:00:00.000Z',
  });

  const nestedReply = makePost({
    did: 'did:plc:carol',
    handle: 'carol.bsky.social',
    displayName: 'Carol',
    rkey: 'reply-carol',
    text: 'Nested reply to Alice',
    likeCount: 2,
    createdAt: '2026-01-15T11:30:00.000Z',
  });

  const aliceComment = makePost({
    did: 'did:plc:alice',
    handle: 'alice.bsky.social',
    displayName: 'Alice',
    avatar: 'https://example.com/alice.png',
    rkey: 'reply-alice',
    text: 'First comment with more likes',
    likeCount: 15,
    repostCount: 3,
    replyCount: 1,
    createdAt: '2026-01-15T11:00:00.000Z',
  });

  const bobComment = makePost({
    did: 'did:plc:bob',
    handle: 'bob.bsky.social',
    displayName: 'Bob',
    rkey: 'reply-bob',
    text: 'Earlier comment with fewer likes',
    likeCount: 1,
    repostCount: 0,
    replyCount: 0,
    createdAt: '2026-01-15T10:30:00.000Z',
  });

  return {
    thread: makeThreadNode(rootPost, [
      makeThreadNode(bobComment),
      {
        $type: 'app.bsky.feed.defs#notFoundPost',
        uri: 'at://did:plc:deleted/app.bsky.feed.post/missing',
        notFound: true,
      },
      {
        $type: 'app.bsky.feed.defs#blockedPost',
        uri: 'at://did:plc:blocked/app.bsky.feed.post/blocked',
        blocked: true,
      },
      makeThreadNode(aliceComment, [makeThreadNode(nestedReply)]),
    ]),
  };
}

export function jsonResponse(body: unknown, status: number = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}
