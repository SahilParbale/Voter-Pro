import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';

class GroupWiseList extends StatefulWidget {
  final String title;
  final String rpcFunction;
  final String itemKey; // e.g., 'address', 'caste_name', 'society'
  final String countKey; // e.g., 'voter_count' or 'count'
  final String searchHint;
  final String dbFilterColumn; // e.g. 'v_address' to fetch voters later
  final bool isIlikeFilter;

  const GroupWiseList({
    super.key,
    required this.title,
    required this.rpcFunction,
    required this.itemKey,
    this.countKey = 'voter_count',
    required this.searchHint,
    required this.dbFilterColumn,
    this.isIlikeFilter = false,
  });

  @override
  State<GroupWiseList> createState() => _GroupWiseListState();
}

class _GroupWiseListState extends State<GroupWiseList> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _allGroups = [];
  List<Map<String, dynamic>> _filteredGroups = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchGroups();
  }

  Future<void> _fetchGroups() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Call the Supabase RPC function (matches React's get_xxx_counts)
      final response = await _supabase.rpc(widget.rpcFunction);
      
      final List<Map<String, dynamic>> data = List<Map<String, dynamic>>.from(response as List);
      
      // Sort by count descending. Check both 'count' and 'voter_count' keys
      data.sort((a, b) {
        final countA = (a['count'] ?? a['voter_count'] ?? 0) as int;
        final countB = (b['count'] ?? b['voter_count'] ?? 0) as int;
        return countB.compareTo(countA);
      });

      _allGroups = data;
      _filteredGroups = data;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterGroups(String query) {
    _searchQuery = query;
    setState(() {
      if (query.isEmpty) {
        _filteredGroups = _allGroups;
      } else {
        _filteredGroups = _allGroups.where((group) {
          final itemName = (group[widget.itemKey]?.toString() ?? '').toLowerCase();
          return itemName.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  Future<void> _onGroupSelect(Map<String, dynamic> group) async {
    final itemName = group[widget.itemKey]?.toString() ?? '';
    if (itemName.isEmpty) return;

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Fetch voters for this specific group
      late final List<dynamic> response;
      if (widget.isIlikeFilter) {
        response = await _supabase
            .from('voters')
            .select()
            .ilike(widget.dbFilterColumn, '% $itemName')
            .limit(1000);
      } else {
        response = await _supabase
            .from('voters')
            .select()
            .eq(widget.dbFilterColumn, itemName)
            .limit(1000);
      }
          
      final voters = List<Map<String, dynamic>>.from(response);
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        
        // Navigate to search screen with pre-loaded voters
        context.push(AppRoutes.search, extra: voters);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading voters: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(widget.title),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: AppTheme.primaryColor,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              onChanged: _filterGroups,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white60),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          
          // Count header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            width: double.infinity,
            color: Colors.white,
            child: Text(
              'Total: ${_isLoading ? "..." : _filteredGroups.length}',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text('Error: $_error\nMake sure the RPC exists in Supabase.', textAlign: TextAlign.center))
                    : _filteredGroups.isEmpty
                        ? const Center(child: Text('No groups found'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _filteredGroups.length,
                            itemBuilder: (context, index) {
                              final group = _filteredGroups[index];
                              final itemName = group[widget.itemKey]?.toString() ?? 'Unknown';
                              final count = (group['count'] ?? group['voter_count'] ?? 0).toString();
                              
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  onTap: () => _onGroupSelect(group),
                                  title: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: AppTheme.primaryColor,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          itemName,
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Text(
                                        count,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
