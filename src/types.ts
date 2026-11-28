export interface BlueskyLabel {
  src?: string;
  uri?: string;
  cid?: string;
  val: string;
  neg?: boolean;
  cts?: string;
}

export interface BlueskyAuthor {
  did: string;
  handle: string;
  displayName?: string;
  avatar?: string;
  createdAt?: string;
  labels?: BlueskyLabel[];
}

export interface BlueskyFacetByteSlice {
  byteStart: number;
  byteEnd: number;
}

export interface BlueskyFacetLinkFeature {
  $type: 'app.bsky.richtext.facet#link';
  uri: string;
}

export interface BlueskyFacetMentionFeature {
  $type: 'app.bsky.richtext.facet#mention';
  did: string;
}

export interface BlueskyFacetTagFeature {
  $type: 'app.bsky.richtext.facet#tag';
  tag: string;
}

export interface BlueskyFacetUnknownFeature {
  $type: string;
  [key: string]: unknown;
}

export type BlueskyFacetFeature =
  | BlueskyFacetLinkFeature
  | BlueskyFacetMentionFeature
  | BlueskyFacetTagFeature
  | BlueskyFacetUnknownFeature;

export interface BlueskyFacet {
  index: BlueskyFacetByteSlice;
  features: BlueskyFacetFeature[];
}

export interface BlueskyPostRecord {
  $type?: string;
  text: string;
  createdAt: string;
  langs?: string[];
  facets?: BlueskyFacet[];
  reply?: {
    root: { uri: string; cid: string };
    parent: { uri: string; cid: string };
  };
}

export interface BlueskyEmbedImage {
  thumb: string;
  fullsize: string;
  alt: string;
  aspectRatio?: {
    width: number;
    height: number;
  };
}

export interface BlueskyEmbedImagesView {
  $type: 'app.bsky.embed.images#view';
  images: BlueskyEmbedImage[];
}

export interface BlueskyEmbedExternal {
  uri: string;
  title: string;
  description: string;
  thumb?: string;
}

export interface BlueskyEmbedExternalView {
  $type: 'app.bsky.embed.external#view';
  external: BlueskyEmbedExternal;
}

export interface BlueskyEmbedUnknownView {
  $type: string;
  [key: string]: unknown;
}

export type BlueskyEmbedView =
  BlueskyEmbedImagesView | BlueskyEmbedExternalView | BlueskyEmbedUnknownView;

export interface BlueskyPostView {
  uri: string;
  cid: string;
  author: BlueskyAuthor;
  record: BlueskyPostRecord;
  embed?: BlueskyEmbedView;
  replyCount?: number;
  repostCount?: number;
  likeCount?: number;
  quoteCount?: number;
  indexedAt: string;
  labels?: BlueskyLabel[];
}

export interface BlueskyThreadViewPost {
  $type?: 'app.bsky.feed.defs#threadViewPost';
  post: BlueskyPostView;
  parent?: BlueskyThreadNode;
  replies?: BlueskyThreadNode[];
}

export interface BlueskyNotFoundPost {
  $type: 'app.bsky.feed.defs#notFoundPost';
  uri: string;
  notFound: true;
}

export interface BlueskyBlockedPost {
  $type: 'app.bsky.feed.defs#blockedPost';
  uri: string;
  blocked: true;
}

export type BlueskyThreadNode =
  BlueskyThreadViewPost | BlueskyNotFoundPost | BlueskyBlockedPost;

export interface BlueskyGetPostThreadResponse {
  thread: BlueskyThreadNode;
}

export type SortOrder = 'likes' | 'oldest' | 'newest';

export type RichTextSegment =
  | { type: 'text'; text: string }
  | { type: 'link'; text: string; uri: string }
  | { type: 'mention'; text: string; did: string; href: string }
  | { type: 'tag'; text: string; tag: string; href: string };

export interface CommentMeta {
  /** Zero-based nesting depth of this comment relative to the root post's direct replies. */
  depth: number;
  /** Visible, sorted child replies for this comment. */
  replies: BlueskyThreadViewPost[];
  /** Number of visible child replies for this comment. */
  replyCount: number;
  /** Canonical web URL for this post on bsky.app, if derivable. */
  postUrl: string | null;
  /** Parsed rich-text segments (plain text, links, mentions, hashtags). */
  segments: RichTextSegment[];
  /** Parsed creation Date from `post.record.createdAt`, or null if invalid. */
  createdAt: Date | null;
}
