import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';

/// Type alias for filter functions - uses dynamic to handle various query types
typedef QueryFilter = dynamic Function(dynamic query);

/// Advanced search filters - mirrors the web's SearchView filters
/// This class is defined outside VoterService to avoid Dart class nesting issues
class AdvancedSearchFilters {
  final String? term;
  final String? lastName;
  final String? firstName;
  final String? middleName;
  final String? cardNo; // epic_number
  final String? boothNo; // part_no
  final String? srNo; // slnoinpart
  final int? ageFrom;
  final int? ageTo;
  final String? gender;
  final String? caste;
  final String? society;
  final String? nagar;
  final String? favour;
  final String? address;

  const AdvancedSearchFilters({
    this.term,
    this.lastName,
    this.firstName,
    this.middleName,
    this.cardNo,
    this.boothNo,
    this.srNo,
    this.ageFrom,
    this.ageTo,
    this.gender,
    this.caste,
    this.society,
    this.nagar,
    this.favour,
    this.address,
  });

  bool get isEmpty =>
      (term == null || term!.isEmpty) &&
      (lastName == null || lastName!.isEmpty) &&
      (firstName == null || firstName!.isEmpty) &&
      (middleName == null || middleName!.isEmpty) &&
      (cardNo == null || cardNo!.isEmpty) &&
      (boothNo == null || boothNo!.isEmpty) &&
      (srNo == null || srNo!.isEmpty) &&
      ageFrom == null &&
      ageTo == null &&
      (gender == null || gender!.isEmpty || gender == 'Both') &&
      (caste == null || caste!.isEmpty) &&
      (society == null || society!.isEmpty) &&
      (nagar == null || nagar!.isEmpty) &&
      (favour == null || favour!.isEmpty) &&
      (address == null || address!.isEmpty);
}

/// Voter data service that mirrors the web's fetchAllRows utility.
/// Provides centralized data fetching with pagination support.
class VoterService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch all rows from a Supabase table using pagination.
  /// Similar to the web's fetchAllRows function.
  ///
  /// [table] - Table name (default: 'voters')
  /// [columns] - Columns to select (default: '*')
  /// [pageSize] - Number of rows per page (default: 2000)
  /// [filters] - Optional query builder function to apply filters
  ///
  /// Returns a list of all rows from the table.
  Future<List<Map<String, dynamic>>> fetchAllRows({
    String table = kVotersTable,
    String columns = '*',
    int pageSize = 2000,
    QueryFilter? filters,
    String? orderBy = 'slnoinpart',
    bool ascending = true,
  }) async {
    List<Map<String, dynamic>> allRows = [];
    int from = 0;
    int to = pageSize - 1;
    bool hasMore = true;

    while (hasMore) {
      dynamic query = _supabase
          .from(table)
          .select(columns);

      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }

      // Apply any additional filters
      if (filters != null) {
        query = filters(query);
      }

      final response = await query.range(from, to);

      if (response.isEmpty) {
        hasMore = false;
      } else {
        allRows.addAll(List<Map<String, dynamic>>.from(response));

        if (response.length < pageSize) {
          hasMore = false;
        } else {
          from += pageSize;
          to += pageSize;
        }
      }
    }

    return allRows;
  }

  /// Fetch a paginated page of voters.
  ///
  /// [page] - Page number (0-indexed)
  /// [pageSize] - Number of rows per page (default: 50)
  /// [filters] - Optional query builder function to apply filters
  ///
  /// Returns a list of voters for the requested page.
  Future<List<Map<String, dynamic>>> fetchPage({
    required int page,
    int pageSize = 50,
    QueryFilter? filters,
    String orderBy = 'slnoinpart',
    bool ascending = true,
  }) async {
    final start = page * pageSize;
    final end = start + pageSize - 1;

    dynamic query = _supabase
        .from(kVotersTable)
        .select();

    if (filters != null) {
      query = filters(query);
    }

    final response = await query.range(start, end).order(orderBy, ascending: ascending);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Search voters by name, voter ID, or mobile number.
  /// Uses ILIKE for case-insensitive search (PostgreSQL).
  Future<List<Map<String, dynamic>>> searchVoters({
    required String searchTerm,
    int pageSize = 50,
    int page = 0,
    String orderBy = 'slnoinpart',
  }) async {
    final start = page * pageSize;
    final end = start + pageSize - 1;

    // Sanitize search term
    final safeSearchTerm = searchTerm.replaceAll(',', '').trim();

    if (safeSearchTerm.isEmpty) {
      return fetchPage(page: page, pageSize: pageSize);
    }

    final response = await _supabase
        .from(kVotersTable)
        .select()
        .or('applicant_full_name.ilike.*$safeSearchTerm*,epic_number.ilike.*$safeSearchTerm*,mobile_number.ilike.*$safeSearchTerm*')
        .order(orderBy, ascending: true)
        .range(start, end);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Advanced name-wise search - mirrors the web's SearchView fetchVotersPage logic
  /// Uses ILIKE for case-insensitive search and supports multiple filters
  Future<List<Map<String, dynamic>>> searchVotersAdvanced({
    required AdvancedSearchFilters filters,
    int pageSize = 50,
    int page = 0,
    String orderBy = 'slnoinpart',
    bool ascending = true,
  }) async {
    final start = page * pageSize;
    final end = start + pageSize - 1;

    var query = _supabase.from(kVotersTable).select();

    // Apply search term filter (searches in name, epic_number, address, part_no)
    if (filters.term != null && filters.term!.isNotEmpty) {
      final st = filters.term!.trim();
      if (st.isNotEmpty) {
        query = query.or(
          'applicant_full_name.ilike.*$st*,applicant_full_name_l1.ilike.*$st*,epic_number.ilike.*$st*,v_address.ilike.*$st*,v_address_l1.ilike.*$st*,part_no.ilike.*$st*',
        );
      }
    }

    // Apply lastName filter
    if (filters.lastName != null && filters.lastName!.isNotEmpty) {
      final ln = filters.lastName!;
      query = query.or(
        'applicant_full_name.ilike.$ln%,applicant_full_name.ilike.% $ln%,applicant_full_name_l1.ilike.$ln%,applicant_full_name_l1.ilike.% $ln%',
      );
    }

    // Apply firstName filter
    if (filters.firstName != null && filters.firstName!.isNotEmpty) {
      final fn = filters.firstName!;
      query = query.or(
        'applicant_full_name.ilike.$fn %,applicant_full_name.ilike.$fn,applicant_full_name_l1.ilike.$fn %,applicant_full_name_l1.ilike.$fn',
      );
    }

    // Apply middleName filter
    if (filters.middleName != null && filters.middleName!.isNotEmpty) {
      final mn = filters.middleName!;
      query = query.or(
        'applicant_full_name.ilike.*$mn*,applicant_full_name_l1.ilike.*$mn*',
      );
    }

    // Apply cardNo (epic_number) filter
    if (filters.cardNo != null && filters.cardNo!.isNotEmpty) {
      query = query.ilike('epic_number', '%${filters.cardNo}%');
    }

    // Apply boothNo (part_no) filter
    if (filters.boothNo != null && filters.boothNo!.isNotEmpty) {
      query = query.ilike('part_no', '%${filters.boothNo}%');
    }

    // Apply srNo (slnoinpart) filter - supports multiple comma-separated integers
    if (filters.srNo != null && filters.srNo!.isNotEmpty) {
      final srParts = filters.srNo!
          .split(',')
          .map((s) => s.trim())
          .where((s) => int.tryParse(s) != null)
          .toList();
      if (srParts.isNotEmpty) {
        // Use .or() with eq for each value since 'in' is a Dart keyword
        final conditions = srParts.map((sr) => 'slnoinpart.eq.$sr').join(',');
        query = query.or(conditions);
      }
    }

    // Apply age range filter
    if (filters.ageFrom != null && filters.ageFrom! > 0) {
      query = query.gte('age', filters.ageFrom!);
    }
    if (filters.ageTo != null && filters.ageTo! > 0) {
      query = query.lte('age', filters.ageTo!);
    }

    // Apply gender filter
    if (filters.gender != null && filters.gender!.isNotEmpty && filters.gender != 'Both') {
      query = query.eq('gender', filters.gender!);
    }

    // Apply caste filter
    if (filters.caste != null && filters.caste!.isNotEmpty) {
      query = query.ilike('caste', '%${filters.caste}%');
    }

    // Apply society filter
    if (filters.society != null && filters.society!.isNotEmpty) {
      query = query.ilike('society', '%${filters.society}%');
    }

    // Apply nagar filter
    if (filters.nagar != null && filters.nagar!.isNotEmpty) {
      query = query.ilike('nagar', '%${filters.nagar}%');
    }

    // Apply favour filter
    if (filters.favour != null && filters.favour!.isNotEmpty) {
      query = query.ilike('favor_status', '%${filters.favour}%');
    }

    // Apply address filter
    if (filters.address != null && filters.address!.isNotEmpty) {
      query = query.ilike('v_address', '%${filters.address}%');
    }

    // Apply ordering and pagination
    final response = await query
        .order(orderBy, ascending: ascending)
        .range(start, end);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Get voters filtered by a specific field.
  Future<List<Map<String, dynamic>>> getVotersByField({
    required String field,
    required dynamic value,
    int pageSize = 2000,
  }) async {
    return fetchAllRows(
      pageSize: pageSize,
      filters: (query) => query.eq(field, value),
    );
  }

  /// Get count of voters with optional filters.
  Future<int> getVoterCount({QueryFilter? filters}) async {
    // Use a simple approach - fetch all and get length
    // For large datasets, consider using RPC for count
    final voters = await fetchAllRows(filters: filters);
    return voters.length;
  }

  /// Get distinct values for a specific field (e.g., for group-by views).
  Future<List<dynamic>> getDistinctValues(String field) async {
    final response = await _supabase
        .from(kVotersTable)
        .select(field)
        .not(field, 'is', null)
        .neq(field, '')
        .order(field, ascending: true);

    // Extract unique values from response
    final values = response.map((row) => row[field]).toSet().toList();
    return values;
  }

  /// Get voters grouped by a specific field with counts.
  /// Used for group-wise views (address-wise, caste-wise, etc.)
  Future<List<Map<String, dynamic>>> getVotersGroupedBy({
    required String groupField,
    int pageSize = 2000,
  }) async {
    final voters = await fetchAllRows(
      pageSize: pageSize,
      filters: (query) => query
          .not(groupField, 'is', null)
          .neq(groupField, ''),
    );

    // Group voters by the specified field
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final voter in voters) {
      final key = voter[groupField]?.toString() ?? 'Unknown';
      grouped.putIfAbsent(key, () => []).add(voter);
    }

    // Convert to list of group objects
    return grouped.entries.map((entry) {
      return {
        groupField: entry.key,
        'count': entry.value.length,
        'voters': entry.value,
      };
    }).toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
  }

  /// Get voters with special filters (dead, birthday, visited, etc.)
  Future<List<Map<String, dynamic>>> getSpecialVoters({
    required String filterType,
    int pageSize = 2000,
  }) async {
    switch (filterType) {
      case 'dead':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q.eq('is_dead', true),
        );
      case 'birthday':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q.not('birthday', 'is', null),
        );
      case 'visited':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q
              .not('survey_status', 'is', null)
              .neq('survey_status', '')
              .neq('survey_status', 'pending'),
        );
      case 'nonvoters':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q.or('favor_status.is.null,favor_status.neq.voted'),
        );
      case 'partyworker':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q
              .not('party_worker', 'is', null)
              .neq('party_worker', ''),
        );
      case 'favourwise':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q
              .not('favor_status', 'is', null)
              .neq('favor_status', ''),
        );
      case 'mobile':
        return fetchAllRows(
          pageSize: pageSize,
          filters: (q) => q
              .not('mobile_number', 'is', null)
              .neq('mobile_number', ''),
        );
      default:
        return [];
    }
  }

  /// Update a voter record.
  Future<void> updateVoter(String id, Map<String, dynamic> data) async {
    await _supabase
        .from(kVotersTable)
        .update(data)
        .eq('id', id);
  }

  /// Insert a new voter record.
  Future<void> insertVoter(Map<String, dynamic> data) async {
    await _supabase.from(kVotersTable).insert(data);
  }

  /// Delete a voter record.
  Future<void> deleteVoter(String id) async {
    await _supabase.from(kVotersTable).delete().eq('id', id);
  }

  /// Get a single voter by ID.
  Future<Map<String, dynamic>?> getVoterById(String id) async {
    final response = await _supabase
        .from(kVotersTable)
        .select()
        .eq('id', id)
        .maybeSingle();

    return response;
  }

  /// Get statistics using RPC ( mirrors the web's RPC calls )
  Future<Map<String, dynamic>> getVoterStatistics() async {
    try {
      final response = await _supabase.rpc('get_voter_statistics');
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      // Return empty stats if RPC fails
      return {
        'total_voters': 0,
        'age_groups': <String, int>{},
        'gender_groups': <String, int>{},
      };
    }
  }

  /// Get distinct part numbers (booths)
  Future<List<dynamic>> getDistinctPartNumbers() async {
    try {
      final response = await _supabase.rpc('get_distinct_part_numbers');
      return List<dynamic>.from(response as List);
    } catch (e) {
      return [];
    }
  }
}