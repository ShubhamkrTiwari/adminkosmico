import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants.dart';
import '../../providers/notification_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/animated_entrance.dart';

class WhatsAppTab extends StatefulWidget {
  const WhatsAppTab({super.key});

  @override
  State<WhatsAppTab> createState() => _WhatsAppTabState();
}

class _WhatsAppTabState extends State<WhatsAppTab> {
  final _formKey = GlobalKey<FormState>();
  final _whatsappLanguageController = TextEditingController(text: 'en');
  final _whatsappParamsController = TextEditingController();
  String _selectedWhatsAppUser = '';
  String _selectedTemplate = '';
  String _selectedTemplateMessage = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchWhatsAppTemplates();
      context.read<UserProvider>().fetchUsers();
    });
  }

  @override
  void dispose() {
    _whatsappLanguageController.dispose();
    _whatsappParamsController.dispose();
    super.dispose();
  }

  Future<void> _sendWhatsAppMessage() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<NotificationProvider>();
    
    List<String>? bodyParams;
    if (_whatsappParamsController.text.trim().isNotEmpty) {
      bodyParams = _whatsappParamsController.text.trim().split(',').map((e) => e.trim()).toList();
    }

    final success = await provider.sendWhatsAppMessage(
      userId: _selectedWhatsAppUser,
      templateName: _selectedTemplate,
      language: _whatsappLanguageController.text.trim().isEmpty ? 'en' : _whatsappLanguageController.text.trim(),
      bodyParams: bodyParams,
    );

    if (success && mounted) {
      _whatsappParamsController.clear();
      setState(() => _selectedTemplate = '');
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp message sent successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send WhatsApp message. Please check server logs.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.getSubtleGradient(isDark),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isDark),
              const SizedBox(height: 16),
              Expanded(
                child: _buildWhatsAppForm(isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                color: Colors.green,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WhatsApp Messaging',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Send WhatsApp template messages to specific users',
                    style: TextStyle(color: AppColors.getSecondaryTextColor(isDark), fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWhatsAppForm(bool isDark) {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Consumer<UserProvider>(
                builder: (context, userProvider, _) {
                  if (userProvider.users.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    value: (_selectedWhatsAppUser == 'all' || userProvider.users.any((u) => u.id == _selectedWhatsAppUser)) ? _selectedWhatsAppUser : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Select Recipient User *',
                      prefixIcon: const Icon(Icons.person_rounded, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('🌐 ALL USERS (Broadcast to All)', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ),
                      ...userProvider.users.map((u) {
                        return DropdownMenuItem(
                          value: u.id,
                          child: Text('${u.name} (${u.email})', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        );
                      }),
                    ],
                    onChanged: (v) => setState(() => _selectedWhatsAppUser = v ?? ''),
                    validator: (v) => (v == null || v.isEmpty) ? 'Please select a recipient user' : null,
                  );
                },
              ),
              const SizedBox(height: 20),

              Consumer<NotificationProvider>(
                builder: (context, provider, _) {
                  if (provider.isLoading) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  if (provider.whatsappTemplates.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'No templates available.',
                              style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            onPressed: () => provider.fetchWhatsAppTemplates(),
                            color: Colors.orange,
                          ),
                        ],
                      ),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    value: provider.whatsappTemplates.any((t) {
                      final name = t['name']?.toString() ?? t['templateName']?.toString() ?? t['title']?.toString() ?? t['slug']?.toString() ?? t['id']?.toString();
                      return name == _selectedTemplate;
                    }) ? _selectedTemplate : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Select Template *',
                      prefixIcon: const Icon(Icons.description_rounded, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        onPressed: () => provider.fetchWhatsAppTemplates(),
                        tooltip: 'Refresh Templates',
                      ),
                    ),
                    items: provider.whatsappTemplates.map<DropdownMenuItem<String>>((t) {
                      final templateName = t['name']?.toString() ?? t['templateName']?.toString() ?? t['title']?.toString() ?? t['slug']?.toString() ?? t['id']?.toString() ?? 'Unnamed Template';
                      return DropdownMenuItem<String>(
                        value: templateName,
                        child: Text(templateName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedTemplate = v ?? '';
                        if (v != null && v.isNotEmpty) {
                          final provider = context.read<NotificationProvider>();
                          final template = provider.whatsappTemplates.firstWhere(
                            (t) {
                              final name = t['name']?.toString() ?? t['templateName']?.toString() ?? t['title']?.toString() ?? t['slug']?.toString() ?? t['id']?.toString();
                              return name == v;
                            },
                            orElse: () => {},
                          );
                          _selectedTemplateMessage = template['message']?.toString() ?? template['body']?.toString() ?? template['content']?.toString() ?? template['text']?.toString() ?? '';
                        } else {
                          _selectedTemplateMessage = '';
                        }
                      });
                    },
                    validator: (v) => (v == null || v.isEmpty) ? 'Please select a template' : null,
                  );
                },
              ),
              const SizedBox(height: 20),

              if (_selectedTemplateMessage?.isNotEmpty == true)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.preview_rounded, color: Colors.green, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Template Message Preview',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedTemplateMessage ?? '',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.getSecondaryTextColor(isDark),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_selectedTemplateMessage?.isNotEmpty == true) const SizedBox(height: 20),

              TextFormField(
                controller: _whatsappLanguageController,
                decoration: InputDecoration(
                  labelText: 'Language Code',
                  hintText: 'e.g. en, hi, es',
                  prefixIcon: const Icon(Icons.language_rounded, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _whatsappParamsController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Body Parameters (Optional)',
                  hintText: 'Enter comma-separated values for template parameters',
                  helperText: 'Example: John, Order123, ₹500',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.list_rounded, size: 20),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 28),

              Consumer<NotificationProvider>(
                builder: (context, provider, _) {
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: provider.isLoading ? null : _sendWhatsAppMessage,
                      icon: provider.isLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(provider.isLoading ? 'Sending...' : 'Send WhatsApp Message'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
