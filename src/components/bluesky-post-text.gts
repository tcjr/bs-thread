import Component from '@glimmer/component';

import { parseRichText } from '../rich-text.ts';

import type {
  BlueskyFacet,
  BlueskyPostRecord,
  RichTextSegment,
} from '../types.ts';

export interface BlueskyPostTextSignature {
  Args: {
    /** A Bluesky post record containing `text` and optional `facets`. */
    record?: BlueskyPostRecord;
    /** Raw post text (used if `@record` is not passed). */
    text?: string;
    /** Optional Bluesky rich-text facets (used if `@record` is not passed). */
    facets?: BlueskyFacet[];
  };
  Element: HTMLParagraphElement;
}

function getSegmentHref(segment: RichTextSegment): string | null {
  if (segment.type === 'link') {
    return segment.uri;
  }

  if (segment.type === 'mention' || segment.type === 'tag') {
    return segment.href;
  }

  return null;
}

export default class BlueskyPostText extends Component<BlueskyPostTextSignature> {
  get segments(): RichTextSegment[] {
    const text = this.args.record?.text ?? this.args.text ?? '';
    const facets = this.args.record?.facets ?? this.args.facets;

    return parseRichText(text, facets);
  }

  <template>
    <p class="bs-thread__text" ...attributes>
      {{#each this.segments as |segment|}}
        {{#let (getSegmentHref segment) as |href|}}
          {{#if href}}
            <a
              class="bs-thread__link bs-thread__link--{{segment.type}}"
              href={{href}}
              target="_blank"
              rel="noopener noreferrer"
            >{{segment.text}}</a>
          {{else}}
            {{segment.text}}
          {{/if}}
        {{/let}}
      {{/each}}
    </p>
  </template>
}
