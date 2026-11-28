import { describe, test, expect, beforeEach, afterEach, vi } from 'vitest';
import { renderSettled } from '@ember/renderer';

import { mount } from '../../src/index.ts';
import {
  jsonResponse,
  makePost,
  makeSampleThreadResponse,
  makeThreadNode,
} from '../helpers/fixtures.ts';

let element: HTMLElement;

beforeEach(() => {
  element = document.createElement('div');
  document.body.appendChild(element);
});

afterEach(() => {
  vi.restoreAllMocks();
  element.remove();
});

/**
 * The widget renders in a shadow root,
 * so queries start at the root instead of the document.
 */
function query(selector: string) {
  return element.shadowRoot?.querySelector(selector);
}

describe('mount (standalone widget)', () => {
  test('renders a Bluesky thread inside a shadow root', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse(makeSampleThreadResponse()),
    );

    mount(element, {
      uri: 'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    });
    await renderSettled();

    await vi.waitFor(() => {
      expect(query('.bs-thread__list')).toBeTruthy();
    });

    expect(query('.bs-thread__list')?.textContent).toContain(
      'First comment with more likes',
    );
  });

  test('shows an error gracefully when mounted without a uri', async () => {
    const fetchSpy = vi.spyOn(globalThis, 'fetch');

    mount(element);
    await renderSettled();

    expect(fetchSpy).not.toHaveBeenCalled();
    expect(query('.bs-thread__error')?.textContent).toContain('required');
  });

  test('re-fetches on update', async () => {
    vi.spyOn(globalThis, 'fetch')
      .mockResolvedValueOnce(jsonResponse(makeSampleThreadResponse()))
      .mockResolvedValueOnce(
        jsonResponse({
          thread: makeThreadNode(makePost({ rkey: 'next' }), [
            makeThreadNode(
              makePost({
                displayName: 'Updated Author',
                text: 'Updated thread reply',
              }),
            ),
          ]),
        }),
      );

    const widget = mount(element, {
      uri: 'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    });

    await vi.waitFor(() => {
      expect(query('.bs-thread__list')?.textContent).toContain('Alice');
    });

    widget.update({ uri: 'at://did:plc:other/app.bsky.feed.post/next' });
    await renderSettled();

    await vi.waitFor(() => {
      expect(query('.bs-thread__list')?.textContent).toContain(
        'Updated thread reply',
      );
    });
  });

  test('keeps the styles of the host page out', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      jsonResponse(makeSampleThreadResponse()),
    );

    const style = document.createElement('style');

    style.textContent = '.bs-thread__text { color: rgb(255, 0, 0); }';
    document.head.appendChild(style);

    mount(element, {
      uri: 'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    });

    await vi.waitFor(() => {
      expect(query('.bs-thread__text')).toBeTruthy();
    });

    expect(getComputedStyle(query('.bs-thread__text')!).color).not.toBe(
      'rgb(255, 0, 0)',
    );

    style.remove();
  });

  test('removes the widget and aborts in-flight fetch on destroy', async () => {
    let capturedSignal: AbortSignal | undefined;

    vi.spyOn(globalThis, 'fetch').mockImplementation((_url, init) => {
      capturedSignal = init?.signal ?? undefined;

      return new Promise<Response>(() => {
        // Keep pending to verify abort on destroy
      });
    });

    const widget = mount(element, {
      uri: 'https://bsky.app/profile/thebulwark.com/post/3n3cmdin4r22r',
    });
    await renderSettled();

    expect(capturedSignal?.aborted).toBe(false);

    widget.destroy();
    await renderSettled();

    expect(capturedSignal?.aborted).toBe(true);
    expect(element.shadowRoot?.childNodes).toHaveLength(0);
  });
});
