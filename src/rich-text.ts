import type {
  BlueskyFacet,
  BlueskyFacetFeature,
  RichTextSegment,
} from './types.ts';

const encoder = new TextEncoder();
const decoder = new TextDecoder();

function isSafeLinkUri(uri: string): boolean {
  try {
    const parsed = new URL(uri);

    return (
      parsed.protocol === 'https:' ||
      parsed.protocol === 'http:' ||
      parsed.protocol === 'mailto:'
    );
  } catch {
    return false;
  }
}

function segmentFromFeature(
  text: string,
  feature: BlueskyFacetFeature | undefined,
): RichTextSegment {
  if (!feature) {
    return { type: 'text', text };
  }

  if (
    feature.$type === 'app.bsky.richtext.facet#link' &&
    typeof feature.uri === 'string' &&
    isSafeLinkUri(feature.uri)
  ) {
    return { type: 'link', text, uri: feature.uri };
  }

  if (
    feature.$type === 'app.bsky.richtext.facet#mention' &&
    typeof feature.did === 'string' &&
    feature.did.length > 0
  ) {
    return {
      type: 'mention',
      text,
      did: feature.did,
      href: `https://bsky.app/profile/${encodeURIComponent(feature.did)}`,
    };
  }

  if (
    feature.$type === 'app.bsky.richtext.facet#tag' &&
    typeof feature.tag === 'string' &&
    feature.tag.length > 0
  ) {
    return {
      type: 'tag',
      text,
      tag: feature.tag,
      href: `https://bsky.app/hashtag/${encodeURIComponent(feature.tag)}`,
    };
  }

  return { type: 'text', text };
}

/**
 * Splits a Bluesky post's UTF-8 text and byte-indexed facets into renderable segments.
 */
export function parseRichText(
  text: string,
  facets?: BlueskyFacet[],
): RichTextSegment[] {
  if (!text) {
    return [];
  }

  if (!facets || facets.length === 0) {
    return [{ type: 'text', text }];
  }

  const bytes = encoder.encode(text);
  const sorted = [...facets].sort(
    (a, b) => a.index.byteStart - b.index.byteStart,
  );

  const segments: RichTextSegment[] = [];
  let cursor = 0;

  for (const facet of sorted) {
    const start = Math.max(
      cursor,
      Math.min(facet.index.byteStart, bytes.length),
    );
    const end = Math.max(start, Math.min(facet.index.byteEnd, bytes.length));

    if (end <= start) {
      continue;
    }

    if (start > cursor) {
      segments.push({
        type: 'text',
        text: decoder.decode(bytes.subarray(cursor, start)),
      });
    }

    const sliceText = decoder.decode(bytes.subarray(start, end));
    const primaryFeature = facet.features[0];

    segments.push(segmentFromFeature(sliceText, primaryFeature));
    cursor = end;
  }

  if (cursor < bytes.length) {
    segments.push({
      type: 'text',
      text: decoder.decode(bytes.subarray(cursor)),
    });
  }

  return segments;
}
