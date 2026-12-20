/**
 * Each post's clap count on Medium, keyed by the post's Medium id (the hash on the end of its URL).
 * Medium's feed doesn't carry claps and its pages refuse non-browser requests, so the build can't
 * fetch them: copy the numbers from https://medium.com/@stevenboyle64 now and then, and bump
 * `clapsAsOf`. A post missing from here just shows no count.
 */
export const clapsAsOf = "2026-12-20";

export const claps: Record<string, number> = {
  // Programming Languages Are an Abstraction Now
  "7aed955127af": 20,
  // Crafting an Engineering Team That Wins
  "31d0ce6d12d0": 8,
  // How I migrated a multi-million dollar business to a Monorepo at scale with Turborepo
  "4615b78adc71": 169,
};
