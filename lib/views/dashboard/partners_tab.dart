import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../models/partner.dart';
import '../../providers/partner_provider.dart';
import '../../widgets/stat_card.dart';

class PartnersTab extends StatefulWidget {
  const PartnersTab({super.key});

  @override
  State<PartnersTab> createState() => _PartnersTabState();
}

class _PartnersTabState extends State<PartnersTab> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedStatus;
  DateTime? _startDate;
  DateTime? _endDate;
  int _selectedLimit = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData({int page = 1}) {
    final provider = context.read<PartnerProvider>();
    provider.fetchPartners(
      page: page,
      limit: _selectedLimit,
      search: _searchController.text,
      status: _selectedStatus,
      startDate: _startDate,
      endDate: _endDate,
    );
    provider.fetchStats();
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
        child: RefreshIndicator(
          onRefresh: () async => _loadData(),
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(isDark),
                const SizedBox(height: 20),
                _buildStatsSection(isDark),
                const SizedBox(height: 20),
                _buildFilterSection(isDark),
                const SizedBox(height: 20),
                _buildPartnerContent(isDark),
                const SizedBox(height: 16),
                _buildPaginationSection(isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        return Flex(
          direction: isWide ? Axis.horizontal : Axis.vertical,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: isWide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Partner Submissions',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage B2B inquiries, distributorship applications & partner leads',
                  style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 13),
                ),
              ],
            ),
            if (!isWide) const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _handleExportCsv(),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Export CSV'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? Colors.white : AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _loadData(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatsSection(bool isDark) {
    return Consumer<PartnerProvider>(
      builder: (context, provider, _) {
        final stats = provider.stats;
        final totalCount = stats?.total ?? provider.total;
        final todayCount = stats?.todayCount ?? 0;
        final pendingCount = stats?.pendingCount ?? 0;
        final contactedCount = (stats?.byStatus['Contacted'] ?? 0) + (stats?.byStatus['Under Review'] ?? 0);
        final approvedCount = stats?.byStatus['Approved'] ?? 0;

        return LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth > 1100
                ? (constraints.maxWidth - (16 * 4)) / 5
                : (constraints.maxWidth > 700 ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth);

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: cardWidth,
                  height: 132,
                  child: StatCard(
                    title: 'Total Submissions',
                    value: totalCount.toString(),
                    icon: Icons.handshake_rounded,
                    color: Colors.blue,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: 132,
                  child: StatCard(
                    title: 'Submitted Today',
                    value: todayCount.toString(),
                    icon: Icons.today_rounded,
                    color: Colors.purple,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: 132,
                  child: StatCard(
                    title: 'Pending Review',
                    value: pendingCount.toString(),
                    icon: Icons.hourglass_top_rounded,
                    color: Colors.orange,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: 132,
                  child: StatCard(
                    title: 'Under Review/Contacted',
                    value: contactedCount.toString(),
                    icon: Icons.mark_email_read_rounded,
                    color: Colors.teal,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: 132,
                  child: StatCard(
                    title: 'Approved Partners',
                    value: approvedCount.toString(),
                    icon: Icons.check_circle_rounded,
                    color: Colors.green,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildFilterSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by name, company, email, phone, city, state, pin...',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onSubmitted: (_) => _loadData(page: 1),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.search_rounded),
                onPressed: () => _loadData(page: 1),
                tooltip: 'Apply Search',
              ),
              if (_searchController.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: () {
                    _searchController.clear();
                    _loadData(page: 1);
                  },
                ),
            ],
          ),
          const Divider(),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Status: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _selectedStatus,
                    hint: const Text('All Status'),
                    underline: const SizedBox(),
                    dropdownColor: isDark ? Colors.grey[900] : Colors.white,
                    items: [
                      null,
                      'Pending',
                      'Under Review',
                      'Contacted',
                      'Approved',
                      'Rejected',
                      'Closed',
                    ].map((s) {
                      return DropdownMenuItem<String>(
                        value: s,
                        child: Text(s ?? 'All Status', style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedStatus = val);
                      _loadData(page: 1);
                    },
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _selectDateRange(context),
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: Text(
                      _startDate != null && _endDate != null
                          ? '${DateFormat('MMM dd').format(_startDate!)} - ${DateFormat('MMM dd').format(_endDate!)}'
                          : 'Filter Dates',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  if (_startDate != null || _endDate != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        setState(() {
                          _startDate = null;
                          _endDate = null;
                        });
                        _loadData(page: 1);
                      },
                      tooltip: 'Clear Date Filter',
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Show: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 6),
                  DropdownButton<int>(
                    value: _selectedLimit,
                    underline: const SizedBox(),
                    dropdownColor: isDark ? Colors.grey[900] : Colors.white,
                    items: [10, 25, 50, 100].map((l) {
                      return DropdownMenuItem<int>(
                        value: l,
                        child: Text('$l / page', style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedLimit = val);
                        _loadData(page: 1);
                      }
                    },
                  ),
                  if (_searchController.text.isNotEmpty ||
                      _selectedStatus != null ||
                      _startDate != null ||
                      _endDate != null) ...[
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedStatus = null;
                          _startDate = null;
                          _endDate = null;
                        });
                        _loadData(page: 1);
                      },
                      icon: const Icon(Icons.filter_alt_off_rounded, size: 16, color: Colors.redAccent),
                      label: const Text('Reset', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _loadData(page: 1);
    }
  }

  Widget _buildPartnerContent(bool isDark) {
    return Consumer<PartnerProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (provider.error != null) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  Text(provider.error!, style: const TextStyle(color: Colors.redAccent)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _loadData(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (provider.partners.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.group_off_rounded, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text('No partner submissions found',
                      style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600])),
                  const SizedBox(height: 8),
                  Text('Try clearing search or filters to see more results',
                      style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                ],
              ),
            ),
          );
        }

        final isWide = MediaQuery.of(context).size.width > 900;
        return isWide ? _buildPartnerTable(provider.partners, isDark) : _buildPartnerCards(provider.partners, isDark);
      },
    );
  }

  Widget _buildPartnerTable(List<Partner> partners, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.primary.withValues(alpha: 0.05),
                  ),
                  dataRowMaxHeight: 72,
                  columns: const [
                    DataColumn(label: Text('Partner Info', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Contact Details', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Location', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Submitted On', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Admin Notes', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: partners.map((partner) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(partner.name,
                                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                              if (partner.companyName != null && partner.companyName!.isNotEmpty)
                                Text(partner.companyName!,
                                    style: TextStyle(fontSize: 12, color: AppColors.getSecondaryTextColor(isDark))),
                              if (partner.partnerType != null && partner.partnerType!.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    partner.partnerType!,
                                    style: const TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.phone_rounded, size: 12, color: Colors.green),
                                  const SizedBox(width: 4),
                                  Text(partner.phoneNumber, style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                              if (partner.email != null && partner.email!.isNotEmpty)
                                Row(
                                  children: [
                                    const Icon(Icons.email_outlined, size: 12, color: Colors.blue),
                                    const SizedBox(width: 4),
                                    Text(partner.email!,
                                        style: TextStyle(fontSize: 11, color: AppColors.getSecondaryTextColor(isDark))),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            _formatLocation(partner),
                            style: const TextStyle(fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DataCell(_buildStatusBadge(partner.status)),
                        DataCell(
                          Text(
                            partner.createdAt != null
                                ? DateFormat('MMM dd, yyyy\nhh:mm a').format(DateTime.parse(partner.createdAt!))
                                : 'N/A',
                            style: TextStyle(fontSize: 12, color: AppColors.getSecondaryTextColor(isDark)),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Text(
                              partner.adminNotes?.isNotEmpty == true ? partner.adminNotes! : 'No notes',
                              style: TextStyle(
                                fontSize: 12,
                                fontStyle: partner.adminNotes?.isNotEmpty == true ? FontStyle.normal : FontStyle.italic,
                                color: AppColors.getSecondaryTextColor(isDark),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.visibility_rounded, color: Colors.blue, size: 18),
                                tooltip: 'View Details',
                                onPressed: () => _showPartnerDetailsModal(partner),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_note_rounded, color: Colors.orange, size: 20),
                                tooltip: 'Update Status & Notes',
                                onPressed: () => _showUpdateStatusModal(partner),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                                tooltip: 'Delete Partner',
                                onPressed: () => _confirmDelete(partner),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPartnerCards(List<Partner> partners, bool isDark) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: partners.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final partner = partners[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(partner.name,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (partner.companyName != null && partner.companyName!.isNotEmpty)
                          Text(partner.companyName!,
                              style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 13)),
                      ],
                    ),
                  ),
                  _buildStatusBadge(partner.status),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  const Icon(Icons.phone_rounded, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(partner.phoneNumber, style: const TextStyle(fontSize: 13)),
                  if (partner.email != null && partner.email!.isNotEmpty) ...[
                    const SizedBox(width: 16),
                    const Icon(Icons.email_outlined, size: 14, color: Colors.blue),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(partner.email!,
                          style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: Colors.purple),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_formatLocation(partner),
                        style: TextStyle(fontSize: 12, color: AppColors.getSecondaryTextColor(isDark))),
                  ),
                ],
              ),
              if (partner.adminNotes != null && partner.adminNotes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.note_alt_outlined, size: 14, color: Colors.orange),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('Notes: ${partner.adminNotes}',
                            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    partner.createdAt != null
                        ? DateFormat('MMM dd, yyyy • hh:mm a').format(DateTime.parse(partner.createdAt!))
                        : '',
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility_rounded, color: Colors.blue, size: 20),
                        onPressed: () => _showPartnerDetailsModal(partner),
                        tooltip: 'View Details',
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_note_rounded, color: Colors.orange, size: 22),
                        onPressed: () => _showUpdateStatusModal(partner),
                        tooltip: 'Update Status & Notes',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                        onPressed: () => _confirmDelete(partner),
                        tooltip: 'Delete Partner',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    Color bgColor;

    switch (status.trim()) {
      case 'Approved':
        color = Colors.green;
        bgColor = Colors.green.withValues(alpha: 0.12);
        break;
      case 'Contacted':
        color = Colors.teal;
        bgColor = Colors.teal.withValues(alpha: 0.12);
        break;
      case 'Under Review':
        color = Colors.purple;
        bgColor = Colors.purple.withValues(alpha: 0.12);
        break;
      case 'Rejected':
        color = Colors.red;
        bgColor = Colors.red.withValues(alpha: 0.12);
        break;
      case 'Closed':
        color = Colors.grey;
        bgColor = Colors.grey.withValues(alpha: 0.12);
        break;
      case 'Pending':
      default:
        color = Colors.orange;
        bgColor = Colors.orange.withValues(alpha: 0.12);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatLocation(Partner p) {
    final parts = [p.city, p.state, p.country, p.pincode].where((s) => s != null && s.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'N/A';
    return parts.join(', ');
  }

  Widget _buildPaginationSection(bool isDark) {
    return Consumer<PartnerProvider>(
      builder: (context, provider, _) {
        if (provider.pages <= 1) return const SizedBox();

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Page ${provider.page} of ${provider.pages} (${provider.total} items)',
              style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 13),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_rounded, size: 16),
                  onPressed: provider.page > 1
                      ? () => _loadData(page: provider.page - 1)
                      : null,
                ),
                Text('${provider.page}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onPressed: provider.page < provider.pages
                      ? () => _loadData(page: provider.page + 1)
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _showPartnerDetailsModal(Partner partner) async {
    final provider = context.read<PartnerProvider>();
    final detailedPartner = await provider.getPartnerById(partner.id);
    final target = detailedPartner ?? partner;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.handshake_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(target.name, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
                    if (target.companyName != null && target.companyName!.isNotEmpty)
                      Text(target.companyName!, style: TextStyle(fontSize: 13, color: AppColors.getSecondaryTextColor(isDark))),
                  ],
                ),
              ),
              _buildStatusBadge(target.status),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 550),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  _buildDetailTile(Icons.perm_identity_rounded, 'Submission ID', target.id, isDark),
                  _buildDetailTile(Icons.phone_rounded, 'Phone Number', target.phoneNumber, isDark),
                  if (target.email != null && target.email!.isNotEmpty)
                    _buildDetailTile(Icons.email_outlined, 'Email Address', target.email!, isDark),
                  if (target.companyName != null && target.companyName!.isNotEmpty)
                    _buildDetailTile(Icons.business_rounded, 'Company Name', target.companyName!, isDark),
                  if (target.partnerType != null && target.partnerType!.isNotEmpty)
                    _buildDetailTile(Icons.category_rounded, 'Partner Type', target.partnerType!, isDark),
                  _buildDetailTile(Icons.location_on_outlined, 'Address / Location', _formatLocation(target), isDark),
                  if (target.pincode != null && target.pincode!.isNotEmpty)
                    _buildDetailTile(Icons.pin_drop_rounded, 'Pincode / Zip', target.pincode!, isDark),
                  if (target.source != null && target.source!.isNotEmpty)
                    _buildDetailTile(Icons.source_rounded, 'Source', target.source!, isDark),
                  if (target.createdAt != null)
                    _buildDetailTile(
                      Icons.calendar_today_rounded,
                      'Submitted At',
                      DateFormat('MMMM dd, yyyy • hh:mm a').format(DateTime.parse(target.createdAt!)),
                      isDark,
                    ),
                  const SizedBox(height: 12),
                  Text('Admin Notes', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                    ),
                    child: Text(
                      target.adminNotes != null && target.adminNotes!.isNotEmpty
                          ? target.adminNotes!
                          : 'No admin notes recorded yet.',
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: target.adminNotes?.isNotEmpty == true ? FontStyle.normal : FontStyle.italic,
                        color: AppColors.getSecondaryTextColor(isDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showUpdateStatusModal(target);
              },
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: const Text('Update Status'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailTile(IconData icon, String title, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 130,
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.getSecondaryTextColor(isDark),
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  void _showUpdateStatusModal(Partner partner) {
    String currentStatus = partner.status;
    final notesController = TextEditingController(text: partner.adminNotes ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Row(
                children: [
                  Icon(Icons.edit_note_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text('Update Partner Status'),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Partner: ${partner.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    if (partner.companyName != null)
                      Text('Company: ${partner.companyName}', style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 12)),
                    const SizedBox(height: 16),
                    const Text('Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: ['Pending', 'Under Review', 'Contacted', 'Approved', 'Rejected', 'Closed'].contains(currentStatus)
                          ? currentStatus
                          : 'Pending',
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: [
                        'Pending',
                        'Under Review',
                        'Contacted',
                        'Approved',
                        'Rejected',
                        'Closed',
                      ].map((s) {
                        return DropdownMenuItem<String>(
                          value: s,
                          child: Text(s),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => currentStatus = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text('Admin Notes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Add internal comments, call logs, terms discussed...',
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final partnerProvider = context.read<PartnerProvider>();
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final success = await partnerProvider.updatePartnerStatusAndNotes(
                      partner.id,
                      status: currentStatus,
                      adminNotes: notesController.text.trim(),
                    );

                    if (!context.mounted) return;
                    Navigator.pop(dialogContext);
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(success ? 'Partner updated successfully' : 'Failed to update partner'),
                        backgroundColor: success ? Colors.green : Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDelete(Partner partner) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Partner Submission'),
        content: Text('Are you sure you want to permanently delete submission for "${partner.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final partnerProvider = context.read<PartnerProvider>();
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              final success = await partnerProvider.deletePartner(partner.id);

              if (!context.mounted) return;
              Navigator.pop(dialogContext);
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(success ? 'Partner submission deleted' : 'Failed to delete partner'),
                  backgroundColor: success ? Colors.green : Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handleExportCsv() async {
    final csvContent = await context.read<PartnerProvider>().exportCsv();

    if (!mounted) return;

    if (csvContent != null && csvContent.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: csvContent));
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.green),
              SizedBox(width: 8),
              Text('CSV Exported'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('The CSV export data has been copied to your clipboard.'),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    csvContent,
                    style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to export CSV. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
