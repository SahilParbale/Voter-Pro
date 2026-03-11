import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';

class UserDetailScreen extends StatelessWidget {
  final Map<String, dynamic> voter;
  const UserDetailScreen({super.key, required this.voter});

  @override
  Widget build(BuildContext context) {
    final name    = voter['applicant_full_name'] as String? ?? voter['applicant_full_name_l1'] as String? ?? 'Unknown';
    final voterId = voter['voter_id'] as String? ?? '';
    final mobile  = voter['mobile_no'] as String? ?? '';
    final age     = voter['age']?.toString() ?? '';
    final gender  = voter['gender'] as String? ?? '';
    final address = voter['v_address'] as String? ?? '';
    final partNo  = voter['part_no']?.toString() ?? '';
    final caste   = voter['caste_name'] as String? ?? '';
    final education = voter['education'] as String? ?? '';
    final profession = voter['profession'] as String? ?? '';
    final boothAddr  = voter['booth_address'] as String? ?? '';
    final houseNo    = voter['house_number'] as String? ?? '';
    final nagar      = voter['nagar'] as String? ?? '';
    final society    = voter['society'] as String? ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ─── Hero header ───
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            leading: const BackButton(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primaryColor, AppTheme.accentColor],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 32),
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white.withOpacity(0.25),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      if (voterId.isNotEmpty)
                        Text(
                          'ID: $voterId',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ─── Detail fields ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionCard(
                    title: 'Personal Information',
                    icon: Icons.person_outline,
                    children: [
                      _FieldRow('Age', age),
                      _FieldRow('Gender', gender),
                      _FieldRow('Mobile', mobile),
                      _FieldRow('Caste', caste),
                      _FieldRow('Education', education),
                      _FieldRow('Profession', profession),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Address',
                    icon: Icons.location_on_outlined,
                    children: [
                      _FieldRow('Address', address),
                      _FieldRow('House No.', houseNo),
                      _FieldRow('Nagar', nagar),
                      _FieldRow('Society', society),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Voter Details',
                    icon: Icons.how_to_vote_outlined,
                    children: [
                      _FieldRow('Voter ID', voterId),
                      _FieldRow('Part No.', partNo),
                      _FieldRow('Booth Address', boothAddr),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final nonEmpty = children.whereType<_FieldRow>().where((w) => w.value.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const SizedBox.shrink();
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 20),
            ...nonEmpty,
          ],
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String value;
  const _FieldRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
