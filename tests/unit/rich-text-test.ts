import { describe, test, expect } from 'vitest';

import { parseRichText } from '../../src/index.ts';

describe('parseRichText', () => {
  test('returns plain text segment when no facets are provided', () => {
    expect(parseRichText('Hello world')).toEqual([
      { type: 'text', text: 'Hello world' },
    ]);
    expect(parseRichText('')).toEqual([]);
  });

  test('parses links, mentions, and hashtags with UTF-8 byte offsets', () => {
    // 👋 is 4 UTF-8 bytes, followed by space (1 byte) = byte 5
    const text = '👋 @alice.bsky.social check https://emberjs.com #emberjs!';
    const encoder = new TextEncoder();

    const byteRange = (substring: string) => {
      const charStart = text.indexOf(substring);
      const byteStart = encoder.encode(text.slice(0, charStart)).length;
      const byteEnd = byteStart + encoder.encode(substring).length;

      return { byteStart, byteEnd };
    };

    const segments = parseRichText(text, [
      {
        index: byteRange('#emberjs'),
        features: [{ $type: 'app.bsky.richtext.facet#tag', tag: 'emberjs' }],
      },
      {
        index: byteRange('@alice.bsky.social'),
        features: [
          {
            $type: 'app.bsky.richtext.facet#mention',
            did: 'did:plc:alice123',
          },
        ],
      },
      {
        index: byteRange('https://emberjs.com'),
        features: [
          {
            $type: 'app.bsky.richtext.facet#link',
            uri: 'https://emberjs.com',
          },
        ],
      },
    ]);

    expect(segments).toEqual([
      { type: 'text', text: '👋 ' },
      {
        type: 'mention',
        text: '@alice.bsky.social',
        did: 'did:plc:alice123',
        href: 'https://bsky.app/profile/did%3Aplc%3Aalice123',
      },
      { type: 'text', text: ' check ' },
      {
        type: 'link',
        text: 'https://emberjs.com',
        uri: 'https://emberjs.com',
      },
      { type: 'text', text: ' ' },
      {
        type: 'tag',
        text: '#emberjs',
        tag: 'emberjs',
        href: 'https://bsky.app/hashtag/emberjs',
      },
      { type: 'text', text: '!' },
    ]);
  });

  test('falls back to plain text for unsafe link schemes', () => {
    const text = 'click here';
    const segments = parseRichText(text, [
      {
        index: { byteStart: 0, byteEnd: 10 },
        features: [
          {
            $type: 'app.bsky.richtext.facet#link',
            uri: 'javascript:alert(1)',
          },
        ],
      },
    ]);

    expect(segments).toEqual([{ type: 'text', text: 'click here' }]);
  });
});
