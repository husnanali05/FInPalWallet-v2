import type { BoundaryValue, JsonObject } from './types.js';

export function isStringValue(value: BoundaryValue): value is string {
  return typeof value === 'string';
}

export function isFiniteNumber(value: BoundaryValue): value is number {
  return typeof value === 'number' && Number.isFinite(value);
}

export function isJsonObject(value: BoundaryValue): value is JsonObject {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

export function readTrimmedString(value: BoundaryValue, maxLength?: number): string {
  if (!isStringValue(value)) return '';

  const trimmed = value.trim();

  return maxLength !== undefined ? trimmed.slice(0, maxLength) : trimmed;
}

export function parseJsonObjectText(rawText: string): JsonObject | null {
  try {
    const parsed: BoundaryValue = JSON.parse(rawText);

    return isJsonObject(parsed) ? parsed : null;
  } catch {
    return null;
  }
}
