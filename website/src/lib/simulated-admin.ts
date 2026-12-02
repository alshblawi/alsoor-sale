export const websiteSignupChannel = "website";
export const flutterSignupChannel = "flutter";
export const administrativeBaseline = 267037;
export const simulatedSampleCount = 600;

export const simulatedCategorySlugs = [
  "vehicles",
  "real-estate",
  "electronics",
  "contracting",
  "services",
  "camping",
  "sports",
  "animals",
  "fashion-family",
  "fashion-toys",
  "agriculture",
  "gifts",
  "furniture",
  "jobs",
  "education",
  "miscellaneous",
] as const;

export type SimulatedChoice = { id: string; simulated: boolean };

export function selectAllSimulated(rows: SimulatedChoice[]) {
  return rows.filter((row) => row.simulated && row.id).map((row) => row.id);
}

export function idsForSimulatedDeletion(rows: SimulatedChoice[], selected: string[]) {
  const allowed = new Set(selectAllSimulated(rows));
  if (selected.length === 0 || selected.some((id) => !allowed.has(id))) {
    throw new Error("not_simulated_listing");
  }
  return selected;
}

export class RegistrationLedger {
  baseline = administrativeBaseline;
  flutterVerified = 0;
  readonly counted = new Set<string>();

  get displayed() {
    return this.baseline + this.flutterVerified;
  }

  record(input: { userId: string; channel: string; confirmed: boolean; existedBefore: boolean }) {
    if (!input.userId || input.existedBefore || !input.confirmed) return null;
    if (input.channel !== flutterSignupChannel) return null;
    if (this.counted.has(input.userId)) return null;
    this.counted.add(input.userId);
    this.flutterVerified += 1;
    return this.displayed;
  }
}
