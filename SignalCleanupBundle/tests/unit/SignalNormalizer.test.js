import test from 'node:test';
import assert from 'node:assert/strict';

import { normalizeSignal } from '../../src/core/SignalNormalizer.js';

test('normalizes signal to peak amplitude 1', () => {
  assert.deepEqual(
    normalizeSignal([2, 4, 8]),
    [0.25, 0.5, 1]
  );
});

test('preserves negative polarity', () => {
  assert.deepEqual(
    normalizeSignal([-4, 0, 2, 4]),
    [-1, 0, 0.5, 1]
  );
});

test('handles zero signal', () => {
  assert.deepEqual(
    normalizeSignal([0, 0, 0]),
    [0, 0, 0]
  );
});

test('handles empty signal', () => {
  assert.deepEqual(
    normalizeSignal([]),
    []
  );
});

test('rejects non-array input', () => {
  assert.throws(
    () => normalizeSignal('invalid'),
    {
      name: 'TypeError',
      message: 'samples must be an array'
    }
  );
});

test('rejects non-finite samples', () => {
  assert.throws(
    () => normalizeSignal([1, NaN, 2]),
    {
      name: 'TypeError',
      message: 'all samples must be finite numbers'
    }
  );

  assert.throws(
    () => normalizeSignal([1, Infinity]),
    {
      name: 'TypeError',
      message: 'all samples must be finite numbers'
    }
  );
});

test('does not mutate the input array', () => {
  const input = [2, 4, 8];
  const original = [...input];

  normalizeSignal(input);

  assert.deepEqual(input, original);
});
