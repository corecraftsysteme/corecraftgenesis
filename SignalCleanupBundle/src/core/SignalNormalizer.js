/**
 * SignalNormalizer
 *
 * Deterministic normalization of numeric signal samples.
 */

export function normalizeSignal(samples) {
  if (!Array.isArray(samples)) {
    throw new TypeError('samples must be an array');
  }

  if (samples.length === 0) {
    return [];
  }

  for (const sample of samples) {
    if (typeof sample !== 'number' || !Number.isFinite(sample)) {
      throw new TypeError('all samples must be finite numbers');
    }
  }

  const peak = Math.max(
    ...samples.map((sample) => Math.abs(sample))
  );

  if (peak === 0) {
    return samples.map(() => 0);
  }

  return samples.map((sample) => sample / peak);
}
