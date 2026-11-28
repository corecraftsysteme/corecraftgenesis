import test from 'node:test';
import assert from 'node:assert/strict';

import {
  cleanSignal,
  removeDcOffset
} from '../../modules/cleanup/SignalCleaner.js';

test('removes DC offset', () => {
  assert.deepEqual(
    removeDcOffset([2, 4, 6]),
    [-2, 0, 2]
  );
});

test('runs DC removal and normalization', () => {
  assert.deepEqual(
    cleanSignal([2, 4, 6]),
    [-1, 0, 1]
  );
});

test('supports normalization without DC removal', () => {
  assert.deepEqual(
    cleanSignal([2, 4, 8], {
      removeDC: false,
      normalize: true
    }),
    [0.25, 0.5, 1]
  );
});

test('supports DC removal without normalization', () => {
  assert.deepEqual(
    cleanSignal([2, 4, 6], {
      removeDC: true,
      normalize: false
    }),
    [-2, 0, 2]
  );
});

test('supports cleanup operations disabled', () => {
  assert.deepEqual(
    cleanSignal([2, 4, 8], {
      removeDC: false,
      normalize: false
    }),
    [2, 4, 8]
  );
});

test('handles empty signals', () => {
  assert.deepEqual(
    cleanSignal([]),
    []
  );
});

test('rejects invalid samples', () => {
  assert.throws(
    () => cleanSignal('invalid'),
    TypeError
  );

  assert.throws(
    () => cleanSignal([1, NaN, 2]),
    TypeError
  );

  assert.throws(
    () => cleanSignal([1, Infinity]),
    TypeError
  );
});

test('does not mutate input', () => {
  const input = [2, 4, 6];
  const original = [...input];

  cleanSignal(input);

  assert.deepEqual(input, original);
});
