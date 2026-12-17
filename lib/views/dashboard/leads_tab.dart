import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../providers/lead_provider.dart';
import '../../models/lead.dart';

class LeadsTab extends StatefulWidget {
  const LeadsTab({super.key});

  @override
  State<LeadsTab> createState() => _LeadsTabState();
}

class _LeadsTabState extends State<LeadsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LeadProvider>().fetchLeads();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.getSubtleGradient(isDark)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(isDark),
              const SizedBox(height: 24),
              _buildSearchBar(isDark),
              const SizedBox(height: 20),
              Expanded(child: _buildLeadsList(isDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Leads Management', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
            Text('View and manage potential customer leads', style: TextStyle(color: AppColors.getSecondaryTextColor(isDark))),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => context.read<LeadProvider>().fetchLeads(),
          tooltip: 'Refresh Leads',
        ),
      ],
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
      decoration: InputDecoration(
        hintText: 'Search leads by name or phone number...',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: isDark ? Colors.grey[900] : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildLeadsList(bool isDark) {
    return Consumer<LeadProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null) {
          return Center(child: Text(provider.error!, style: const TextStyle(color: Colors.red)));
        }

        final filtered = provider.leads.where((l) {
          if (_searchQuery.isEmpty) return true;
          return l.name.toLowerCase().contains(_searchQuery) || l.phoneNumber.contains(_searchQuery);
        }).toList();

        if (filtered.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_search_rounded, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No leads found', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final lead = filtered[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lead.name, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).textTheme.bodyLarge?.color)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone_rounded, size: 14, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text(lead.phoneNumber, style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 13)),
                          ],
                        ),
                        if (lead.createdAt != null) ...[
                          const SizedBox(height: 2),
                          Text('Created: ${DateFormat('MMM dd, yyyy • hh:mm a').format(DateTime.parse(lead.createdAt!))}', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.visibility_rounded, color: Colors.blue),
                    onPressed: () => _showLeadDetails(lead),
                    tooltip: 'View Details',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                    onPressed: () => _confirmDelete(lead),
                    tooltip: 'Delete Lead',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showLeadDetails(Lead lead) async {
    final provider = context.read<LeadProvider>();
    final detailedLead = await provider.getLeadById(lead.id);
    final target = detailedLead ?? lead;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(target.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${target.id}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(height: 20),
            ListTile(
              leading: const Icon(Icons.phone_rounded, color: Colors.green),
              title: const Text('Phone Number'),
              subtitle: Text(target.phoneNumber),
            ),
            if (target.mobile != null && target.mobile!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.phone_android_rounded, color: Colors.blue),
                title: const Text('Mobile'),
                subtitle: Text(target.mobile!),
              ),
            if (target.createdAt != null)
              ListTile(
                leading: const Icon(Icons.calendar_today_rounded, color: Colors.orange),
                title: const Text('Created At'),
                subtitle: Text(DateFormat('MMM dd, yyyy • hh:mm a').format(DateTime.parse(target.createdAt!))),
              ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Lead lead) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Lead'),
        content: Text('Are you sure you want to delete lead "${lead.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await context.read<LeadProvider>().deleteLead(lead.id);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Lead deleted successfully' : 'Failed to delete lead'),
                    backgroundColor: success ? Colors.green : Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
