import type { TOC } from '@ember/component/template-only';

import BlueskyComments from './components/bluesky-comments.gts';

import type { SortOrder } from './types.ts';

export interface WidgetSignature {
  Args: {
    uri: string;
    depth?: number;
    sortBy?: SortOrder;
    apiUrl?: string;
    showHeader?: boolean;
  };
}

const Widget: TOC<WidgetSignature> = <template>
  {{!
    The widget renders in a shadow root.
    These styles apply only to the widget,
    and the styles of the host page do not apply here.
  }}
  <style>
    :host {
      display: block;
      font-family:
        system-ui,
        -apple-system,
        sans-serif;
    }
  </style>

  <BlueskyComments
    @uri={{@uri}}
    @depth={{@depth}}
    @sortBy={{@sortBy}}
    @apiUrl={{@apiUrl}}
    @showHeader={{@showHeader}}
  />
</template>;

export default Widget;
