import { normalizeSignal } from '../../src/core/SignalNormalizer.js';

function validateSamples(samples) {
  if (!Array.isArray(samples)) {
    throw new TypeError('samples must be an array');
  }

  for (const sample of samples) {
    if (typeof sample !== 'number' || !Number.isFinite(sample)) {
      throw new TypeError('all samples must be finite numbers');
    }
  }
}

function removeDcOffset(samples) {
  if (samples.length === 0) {
    return [];
  }

  const mean =
    samples.reduce((sum, sample) => sum + sample, 0) /
    samples.length;

  return samples.map((sample) => sample - mean);
}

export function cleanSignal(
  samples,
  {
    removeDC = true,
    normalize = true
  } = {}
) {
  validateSamples(samples);

  let result = [...samples];

  if (removeDC) {
    result = removeDcOffset(result);
  }

  if (normalize) {
    result = normalizeSignal(result);
  }

  return result;
}

export { removeDcOffset };
