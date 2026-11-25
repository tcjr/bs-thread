/**
 * This tries to follow what the official blueprints are doing more closely
 * but in a way that abstracts the dependencies and configuration
 * out of your project.
 *
 * Handles: (G)TS + (G)JS, QUnit, Supporting Node files
 */
import { ember } from 'ember-eslint';

export default [
  // Tests use Vitest rather than QUnit; drop ember-eslint's QUnit rules so
  // rules like `qunit/require-expect` don't flag Vitest's `expect()` calls.
  ...ember
    .recommended(import.meta.dirname)
    .filter((config) => config.name !== 'ember-eslint:tests/qunit'),
];
