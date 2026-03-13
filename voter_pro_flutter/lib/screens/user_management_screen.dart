import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _admins = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    try {
      final response = await _supabase
          .from('admins')
          .select()
          .order('last_login', ascending: false);
          
      setState(() {
        _admins = List<Map<String, dynamic>>.from(response as List);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showPermissionsDialog(Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: ListView(
                controller: scrollController,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'User Permissions',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context)),
                    ]),
                  const SizedBox(height: 16),
                  Text(
                    user['name']?.toString() ?? 'Unknown User',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text(
                    user['mobile_number']?.toString() ?? '',
                    style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  const Text('Available Permissions', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  
                  ...[
                    'Dashboard Access',
                    'Report Generation',
                    'User Management',
                    'Survey Creation',
                    'Data Export',
                    'Settings Access'
                  ].map((perm) {
                    return CheckboxListTile(
                      title: Text(perm, style: const TextStyle(fontSize: 14)),
                      value: true, // Mocked as true for demo
                      onChanged: (v) {},
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      dense: true);
                  }),
                  
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryDark,
                            foregroundColor: Colors.white),
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Permissions saved')));
                          },
                          child: const Text('Save Changes'))),
                    ])
                ]));
          });
      });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    final filteredAdmins = _admins.where((admin) {
      final name = admin['name']?.toString().toLowerCase() ?? '';
      final mobile = admin['mobile_number']?.toString() ?? '';
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || mobile.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // ─── Fixed Curved Header ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 160,
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.primaryDark,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (Navigator.canPop(context))
                            IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                              onPressed: () => context.pop(),
                            ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.dashboard_users.toUpperCase(),
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Search Bar
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          onChanged: (val) => setState(() => _searchQuery = val),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            hintText: 'Search for users...',
                            hintStyle: GoogleFonts.inter(color: Colors.black38, fontSize: 14),
                            prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryDark),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ─── Main Content ───
          Padding(
            padding: const EdgeInsets.only(top: 170),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryDark))
                : filteredAdmins.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.people_outline, size: 64, color: Colors.black12),
                            const SizedBox(height: 16),
                            Text(
                              'No Users Found',
                              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black38),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: filteredAdmins.length,
                        itemBuilder: (context, index) {
                          final admin = filteredAdmins[index];
                          final name = admin['name']?.toString() ?? 'Unknown';
                          final mobile = admin['mobile_number']?.toString() ?? '-';
                          final email = admin['email']?.toString() ?? 'Not provided';
                          final lastLoginStr = admin['last_login']?.toString();
                          
                          String formattedDate = '-';
                          if (lastLoginStr != null) {
                            try {
                              final dt = DateTime.parse(lastLoginStr);
                              formattedDate = '${dt.day}/${dt.month}/${dt.year}';
                            } catch (_) {}
                          }

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.black.withOpacity(0.05)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: AppTheme.primaryDark.withOpacity(0.1),
                                            foregroundColor: AppTheme.primaryDark,
                                            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(name, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                                              Text(mobile, style: GoogleFonts.inter(color: Colors.black45, fontSize: 13, fontWeight: FontWeight.w500)),
                                            ]),
                                        ]),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(12)),
                                        child: Text('Active', style: GoogleFonts.inter(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold))),
                                    ]),
                                  const SizedBox(height: 16),
                                  _DetailRow(Icons.email_outlined, 'Email', email),
                                  const SizedBox(height: 8),
                                  _DetailRow(Icons.access_time_rounded, 'Last Login', formattedDate),
                                  const Divider(height: 24, color: AppTheme.lightBorder),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _ActionBtn(
                                          icon: Icons.settings_rounded,
                                          label: 'Access',
                                          onPressed: () => _showPermissionsDialog(admin),
                                        )),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ActionBtn(
                                          icon: Icons.local_activity_outlined,
                                          label: 'Activity',
                                          onPressed: () {},
                                        )),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ActionBtn(
                                          icon: Icons.assignment_outlined,
                                          label: 'Survey',
                                          onPressed: () {},
                                        )),
                                    ]),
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

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.black26),
        const SizedBox(width: 8),
        Text('$label: ', style: GoogleFonts.inter(color: Colors.black38, fontSize: 12, fontWeight: FontWeight.w600)),
        Expanded(child: Text(value, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.black87), overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _ActionBtn({required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        foregroundColor: AppTheme.primaryDark,
        side: BorderSide(color: AppTheme.primaryDark.withOpacity(0.2)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
