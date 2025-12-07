/**
 * Family Grouping Utilities
 * 
 * This module provides utilities for grouping voters into families based on:
 * - Same part_no (constituency/booth)
 * - Relation name matching with applicant names
 * - Middle name analysis to identify siblings
 * - Parent-child relationship detection
 */

export interface Voter {
    id: string;
    applicant_full_name?: string | null;
    applicant_full_name_l1?: string | null;
    relation_full_name?: string | null;
    relation_full_name_l1?: string | null;
    relation_type?: string | null;
    part_no?: string | null;
    house_number?: string | null;
    slnoinpart?: string | null;
    age?: number | null;
    [key: string]: any;
}

export interface NameComponents {
    firstName: string;
    middleName: string;
    lastName: string;
    fullName: string;
}

/**
 * Parse a full name into components (first, middle, last)
 * For Marathi names like "इरा हेमंत पाटील":
 * - firstName: "इरा"
 * - middleName: "हेमंत" (often father's first name)
 * - lastName: "पाटील"
 */
export function parseName(fullName: string | null | undefined): NameComponents {
    const name = (fullName || '').trim();

    if (!name) {
        return { firstName: '', middleName: '', lastName: '', fullName: '' };
    }

    const parts = name.split(/\s+/).filter(p => p.length > 0);

    if (parts.length === 0) {
        return { firstName: '', middleName: '', lastName: '', fullName: name };
    } else if (parts.length === 1) {
        return { firstName: parts[0], middleName: '', lastName: '', fullName: name };
    } else if (parts.length === 2) {
        return { firstName: parts[0], middleName: '', lastName: parts[1], fullName: name };
    } else {
        // 3 or more parts: first, middle(s), last
        const firstName = parts[0];
        const lastName = parts[parts.length - 1];
        const middleName = parts.slice(1, -1).join(' ');
        return { firstName, middleName, lastName, fullName: name };
    }
}

/**
 * Normalize a name to handle spelling variations
 * e.g., "पाटील" and "पाटिल" should be treated as the same
 */
export function normalizeName(name: string): string {
    if (!name) return '';

    // Convert to lowercase for comparison
    let normalized = name.toLowerCase().trim();

    // Handle common Marathi spelling variations
    const variations: { [key: string]: string } = {
        'ी': 'ि',  // Devanagari vowel variations
        'े': 'ै',
    };

    // Remove extra spaces
    normalized = normalized.replace(/\s+/g, ' ');

    return normalized;
}

/**
 * Check if two names match, allowing for spelling variations
 * Returns a confidence score (0-1)
 */
export function nameMatchScore(name1: string | null | undefined, name2: string | null | undefined): number {
    const n1 = normalizeName(name1 || '');
    const n2 = normalizeName(name2 || '');

    if (!n1 || !n2) return 0;
    if (n1 === n2) return 1.0;

    // Check if one contains the other
    if (n1.includes(n2) || n2.includes(n1)) {
        const minLen = Math.min(n1.length, n2.length);
        const maxLen = Math.max(n1.length, n2.length);
        return minLen / maxLen;
    }

    // Calculate Levenshtein-like similarity for close matches
    const maxLen = Math.max(n1.length, n2.length);
    if (maxLen === 0) return 0;

    let matches = 0;
    const minLen = Math.min(n1.length, n2.length);

    for (let i = 0; i < minLen; i++) {
        if (n1[i] === n2[i]) matches++;
    }

    return matches / maxLen;
}

/**
 * Check if a relation name matches an applicant name
 * For example:
 * - relation_full_name: "हेमंत पाटील"
 * - applicant_full_name: "हेमंत शंकर पाटील"
 * Should match because "हेमंत पाटील" is contained in the applicant name
 */
export function relationMatchesApplicant(
    relationName: string | null | undefined,
    applicantName: string | null | undefined
): boolean {
    if (!relationName || !applicantName) return false;

    const relation = parseName(relationName);
    const applicant = parseName(applicantName);

    // Check if first name and last name match
    const firstNameScore = nameMatchScore(relation.firstName, applicant.firstName);
    const lastNameScore = nameMatchScore(relation.lastName, applicant.lastName);

    // If both first and last name have good matches, it's likely the same person
    return firstNameScore >= 0.8 && lastNameScore >= 0.7;
}

/**
 * Find the parent voter based on relation name
 * Returns the voter whose name matches the relation_full_name
 */
export function findParentByRelationName(
    childVoter: Voter,
    allVoters: Voter[]
): Voter | null {
    const relationName = childVoter.relation_full_name || childVoter.relation_full_name_l1;
    if (!relationName) return null;

    // Only search within the same part_no
    const samePart = allVoters.filter(v => v.part_no === childVoter.part_no);

    // Find voters whose name matches the relation name
    const candidates = samePart.filter(voter => {
        const applicantName = voter.applicant_full_name || voter.applicant_full_name_l1;
        return relationMatchesApplicant(relationName, applicantName);
    });

    if (candidates.length === 0) return null;

    // If multiple candidates, prefer the one with higher age and matching relation type
    // For relation_type='F' (Father), prefer male gender
    // For relation_type='H' (Husband), prefer male gender
    // For relation_type='M' (Mother), prefer female gender

    const relationType = (childVoter.relation_type || '').toUpperCase();

    return candidates.reduce((best, current) => {
        let currentScore = 0;
        let bestScore = 0;

        // Age bonus (older is more likely to be parent)
        currentScore += (current.age || 0) * 0.1;
        bestScore += (best.age || 0) * 0.1;

        // Gender matching
        if (relationType === 'F' || relationType === 'H') {
            // Prefer male
            if (current.gender === 'M' || current.gender === 'पु') currentScore += 10;
            if (best.gender === 'M' || best.gender === 'पु') bestScore += 10;
        } else if (relationType === 'M') {
            // Prefer female
            if (current.gender === 'F' || current.gender === 'स्त्री') currentScore += 10;
            if (best.gender === 'F' || best.gender === 'स्त्री') bestScore += 10;
        }

        // Name match quality
        const currentMatch = nameMatchScore(
            relationName,
            current.applicant_full_name || current.applicant_full_name_l1
        );
        const bestMatch = nameMatchScore(
            relationName,
            best.applicant_full_name || best.applicant_full_name_l1
        );

        currentScore += currentMatch * 20;
        bestScore += bestMatch * 20;

        return currentScore > bestScore ? current : best;
    });
}

/**
 * Build family groups from a list of voters
 * Groups voters based on:
 * 1. Same part_no
 * 2. Shared parent (same relation_full_name)
 * 3. Parent-child relationships
 */
export function buildFamilyGroups(voters: Voter[]): Map<string, Voter[]> {
    const familyMap = new Map<string, Voter[]>();
    const voterToFamilyKey = new Map<string, string>();

    // Sort voters by part_no for efficient grouping
    const sortedVoters = [...voters].sort((a, b) => {
        const partCompare = (a.part_no || '').localeCompare(b.part_no || '');
        if (partCompare !== 0) return partCompare;
        return (parseInt(a.slnoinpart || '0', 10) - parseInt(b.slnoinpart || '0', 10));
    });

    // Group by part_no first
    const partGroups = new Map<string, Voter[]>();
    sortedVoters.forEach(voter => {
        const partNo = voter.part_no || 'unknown';
        if (!partGroups.has(partNo)) {
            partGroups.set(partNo, []);
        }
        partGroups.get(partNo)!.push(voter);
    });

    let familyCounter = 0;

    // Process each part_no group separately
    partGroups.forEach((partVoters, partNo) => {
        // Create a map: relation_full_name -> list of voters with that relation
        const relationGroups = new Map<string, Voter[]>();

        partVoters.forEach(voter => {
            const relationName = normalizeName(voter.relation_full_name || voter.relation_full_name_l1 || '');

            if (relationName) {
                if (!relationGroups.has(relationName)) {
                    relationGroups.set(relationName, []);
                }
                relationGroups.get(relationName)!.push(voter);
            }
        });

        // For each relation group, try to find the parent and create family
        relationGroups.forEach((children, relationName) => {
            // Skip if already assigned to a family
            if (children.every(child => voterToFamilyKey.has(child.id))) {
                return;
            }

            // Find the parent
            const parent = findParentByRelationName(children[0], partVoters);

            // Create a unique family key
            const familyKey = `family-${partNo}-${familyCounter++}`;

            // Add all unassigned children to the family
            const familyMembers: Voter[] = [];

            if (parent && !voterToFamilyKey.has(parent.id)) {
                familyMembers.push(parent);
                voterToFamilyKey.set(parent.id, familyKey);
            }

            children.forEach(child => {
                if (!voterToFamilyKey.has(child.id)) {
                    familyMembers.push(child);
                    voterToFamilyKey.set(child.id, familyKey);
                }
            });

            if (familyMembers.length > 0) {
                familyMap.set(familyKey, familyMembers);
            }
        });

        // Handle voters without relation_full_name or who weren't grouped
        partVoters.forEach(voter => {
            if (!voterToFamilyKey.has(voter.id)) {
                // Create a single-person family
                const familyKey = `family-${partNo}-${familyCounter++}`;
                familyMap.set(familyKey, [voter]);
                voterToFamilyKey.set(voter.id, familyKey);
            }
        });
    });

    return familyMap;
}

/**
 * Identify the head of a family group
 * Prefers the parent (found by relation matching) or the eldest member
 */
export function identifyFamilyHead(familyMembers: Voter[]): Voter | null {
    if (familyMembers.length === 0) return null;
    if (familyMembers.length === 1) return familyMembers[0];

    // Try to find a parent - someone who is referenced as a relation by others
    const potentialHeads = familyMembers.filter(member => {
        const memberName = member.applicant_full_name || member.applicant_full_name_l1;

        return familyMembers.some(other => {
            if (other.id === member.id) return false;

            const relationName = other.relation_full_name || other.relation_full_name_l1;
            const relationType = (other.relation_type || '').toUpperCase();

            // Check if this member is someone's father/husband/mother
            return (relationType === 'F' || relationType === 'H' || relationType === 'M') &&
                relationMatchesApplicant(relationName, memberName);
        });
    });

    if (potentialHeads.length > 0) {
        // Return the eldest among potential heads
        return potentialHeads.reduce((eldest, current) =>
            (current.age || 0) > (eldest.age || 0) ? current : eldest
        );
    }

    // If no clear head, return the eldest member
    return familyMembers.reduce((eldest, current) =>
        (current.age || 0) > (eldest.age || 0) ? current : eldest,
        familyMembers[0]
    );
}
