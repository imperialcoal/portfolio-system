import { PortfolioDocument, CURRENT_SCHEMA_VERSION } from "./index";

/**
 * Returns a valid empty PortfolioDocument to seed the portfolio-content repo.
 * Used by the builder when initializing a new content repo.
 */
export function createEmptyPortfolioDocument(): PortfolioDocument {
  return {
    schemaVersion: CURRENT_SCHEMA_VERSION,
    lastUpdatedAt: new Date().toISOString(),
    profile: {
      name: "",
      title: "",
      tagline: "",
      bio: "",
      availableForWork: false,
      socials: [],
    },
    skills: [],
    experience: [],
    education: [],
    projectRefs: [],
  };
}
