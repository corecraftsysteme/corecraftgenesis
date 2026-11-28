import test from 'node:test';
import assert from 'node:assert/strict';

import packageInfo from '../../src/index.js';

test('packageInfo contains the expected package metadata', () => {
  assert.equal(packageInfo.name, 'signal-cleanup-bundle');
  assert.equal(packageInfo.version, '0.1.0');
  assert.equal(packageInfo.status, 'initial');
  assert.equal(Object.isFrozen(packageInfo), true);
});
