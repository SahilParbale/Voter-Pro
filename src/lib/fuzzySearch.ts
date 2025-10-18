import Fuse from 'fuse.js';

interface Voter {
  id: string;
  name: string;
  address?: string;
  cardNo?: string;
  house_number?: string;
  mobile?: string;
  [key: string]: any;
}

/**
 * Fuzzy search for voters with spelling mistake tolerance
 * Handles voice recognition inaccuracies and typos
 */
export const fuzzySearchVoters = (
  voters: Voter[],
  searchTerm: string,
  searchFields: string[] = ['name', 'address', 'cardNo', 'house_number', 'mobile']
): Voter[] => {
  if (!searchTerm || searchTerm.trim() === '') {
    return voters;
  }

  // Configure Fuse.js for fuzzy searching
  const fuseOptions = {
    keys: searchFields,
    threshold: 0.4, // 0.0 = perfect match, 1.0 = match anything (0.4 is good for voice recognition)
    distance: 100, // Maximum distance between characters
    minMatchCharLength: 2, // Minimum characters to start matching
    ignoreLocation: true, // Search anywhere in the string
    findAllMatches: true,
    useExtendedSearch: false,
    shouldSort: true, // Sort by relevance
  };

  const fuse = new Fuse(voters, fuseOptions);
  const results = fuse.search(searchTerm);

  // Return matched voters sorted by relevance
  return results.map(result => result.item);
};

/**
 * Calculate similarity score between two strings (0-100%)
 * Useful for showing match confidence to users
 */
export const getSimilarityScore = (str1: string, str2: string): number => {
  const fuse = new Fuse([{ text: str1 }], {
    keys: ['text'],
    threshold: 1.0,
    includeScore: true,
  });

  const result = fuse.search(str2);
  if (result.length === 0) return 0;

  // Fuse.js score: 0 = perfect match, 1 = no match
  // Convert to percentage: 100% = perfect, 0% = no match
  const score = result[0].score || 0;
  return Math.round((1 - score) * 100);
};

/**
 * Find best matching voter name from voice input
 * Returns the most likely match even with spelling errors
 */
export const findBestMatch = (
  voters: Voter[],
  voiceInput: string
): { voter: Voter | null; confidence: number } => {
  if (!voiceInput || voters.length === 0) {
    return { voter: null, confidence: 0 };
  }

  const fuse = new Fuse(voters, {
    keys: ['name'],
    threshold: 0.5,
    includeScore: true,
    shouldSort: true,
  });

  const results = fuse.search(voiceInput);
  
  if (results.length === 0) {
    return { voter: null, confidence: 0 };
  }

  const bestMatch = results[0];
  const confidence = Math.round((1 - (bestMatch.score || 0)) * 100);

  return {
    voter: bestMatch.item,
    confidence,
  };
};

/**
 * Get search suggestions based on partial input
 * Useful for autocomplete and voice recognition corrections
 */
export const getSearchSuggestions = (
  voters: Voter[],
  partialInput: string,
  limit: number = 5
): string[] => {
  if (!partialInput || partialInput.length < 2) {
    return [];
  }

  const fuse = new Fuse(voters, {
    keys: ['name'],
    threshold: 0.3,
    distance: 50,
  });

  const results = fuse.search(partialInput);
  const uniqueNames = new Set<string>();

  results.forEach(result => {
    if (result.item.name && uniqueNames.size < limit) {
      uniqueNames.add(result.item.name);
    }
  });

  return Array.from(uniqueNames);
};


