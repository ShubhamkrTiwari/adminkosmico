import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants.dart';
import '../../providers/subscription_provider.dart';
import '../../models/subscription.dart';

class SubscriptionsTab extends StatefulWidget {
  const SubscriptionsTab({super.key});

  @override
  State<SubscriptionsTab> createState() => _SubscriptionsTabState();
}

class _SubscriptionsTabState extends State<SubscriptionsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SubscriptionProvider>().fetchSubscriptions();
      context.read<SubscriptionProvider>().fetchSubscriptionAmount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: !isDesktop 
          ? FloatingActionButton(
              onPressed: () => _showSubscriptionDialog(),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add_rounded, color: Colors.white),
            )
          : null,
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.getSubtleGradient(isDark)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Material(
            color: Colors.transparent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(isDesktop),
                const SizedBox(height: 20),
                _buildGlobalPriceCard(isDark),
                const SizedBox(height: 24),
                Expanded(child: _buildSubscriptionGrid()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDesktop) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildHeaderText(),
        if (isDesktop)
          ElevatedButton.icon(
            onPressed: () => _showSubscriptionDialog(),
            icon: const Icon(Icons.add_box_rounded),
            label: const Text('Add Plan'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 50)),
          ),
      ],
    );
  }

  Widget _buildHeaderText() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Subscription Plans', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
        Text('Manage pricing and features for membership plans', style: TextStyle(color: AppColors.getSecondaryTextColor(isDark))),
      ],
    );
  }

  Widget _buildSubscriptionGrid() {
    return Consumer<SubscriptionProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(provider.error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => provider.fetchSubscriptions(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (provider.subscriptions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.card_membership_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                Text(
                  'No subscription plans yet',
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                const Text('Create your first subscription plan to get started'),
              ],
            ),
          );
        }

        final isDesktop = MediaQuery.of(context).size.width > 900;
        
        if (isDesktop) {
          return GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.7,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
            ),
            itemCount: provider.subscriptions.length,
            itemBuilder: (context, index) {
              return _buildSubscriptionCard(provider.subscriptions[index]);
            },
          );
        } else {
          return ListView.builder(
            itemCount: provider.subscriptions.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildSubscriptionCard(provider.subscriptions[index]),
              );
            },
          );
        }
      },
    );
  }

  Widget _buildSubscriptionCard(Subscription subscription) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
        border: subscription.popular 
            ? Border.all(color: AppColors.primary, width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    subscription.name,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showSubscriptionDialog(subscription: subscription);
                    } else if (value == 'delete') {
                      _showDeleteDialog(subscription);
                    } else if (value == 'toggle_popular') {
                      _togglePopular(subscription);
                    } else if (value == 'toggle_active') {
                      _toggleActive(subscription);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                    PopupMenuItem(value: 'toggle_popular', child: Row(children: [Icon(subscription.popular ? Icons.star_border : Icons.star, size: 18), SizedBox(width: 8), Text(subscription.popular ? 'Remove Popular' : 'Mark Popular')])),
                    PopupMenuItem(value: 'toggle_active', child: Row(children: [Icon(subscription.isActive ? Icons.visibility_off : Icons.visibility, size: 18), SizedBox(width: 8), Text(subscription.isActive ? 'Deactivate' : 'Activate')])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                  ],
                ),
              ],
            ),
            if (subscription.popular)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('Popular', style: GoogleFonts.poppins(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              '₹${subscription.price.toStringAsFixed(0)}',
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            Text(
              '/ ${subscription.durationText}',
              style: TextStyle(
                color: AppColors.getSecondaryTextColor(isDark),
                fontSize: 14,
              ),
            ),
            if (subscription.discountPercentage > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${subscription.discountPercentage.toStringAsFixed(0)}% OFF',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (subscription.description != null && subscription.description!.isNotEmpty)
              Text(
                subscription.description!,
                style: TextStyle(
                  color: AppColors.getSecondaryTextColor(isDark),
                  fontSize: 13,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 16),
            if (subscription.features.isNotEmpty) ...[
              Text(
                'Features:',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...subscription.features.take(3).map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 14, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: TextStyle(
                          color: AppColors.getSecondaryTextColor(isDark),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )),
              if (subscription.features.length > 3)
                Text(
                  '+${subscription.features.length - 3} more features',
                  style: TextStyle(
                    color: AppColors.getSecondaryTextColor(isDark),
                    fontSize: 11,
                  ),
                ),
            ],
            const Spacer(),
            Row(
              children: [
                Icon(
                  subscription.isActive ? Icons.check_circle : Icons.cancel,
                  size: 16,
                  color: subscription.isActive ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 4),
                Text(
                  subscription.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: subscription.isActive ? Colors.green : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSubscriptionDialog({Subscription? subscription}) {
    final isEdit = subscription != null;
    final nameController = TextEditingController(text: isEdit ? subscription.name : '');
    final priceController = TextEditingController(text: isEdit ? subscription.price.toString() : '');
    final durationController = TextEditingController(text: isEdit ? subscription.duration.toString() : '');
    final descriptionController = TextEditingController(text: isEdit ? subscription.description ?? '' : '');
    final discountController = TextEditingController(text: isEdit ? subscription.discountPercentage.toString() : '');
    final maxOrdersController = TextEditingController(text: isEdit ? subscription.maxOrders?.toString() ?? '' : '');
    
    String durationType = isEdit ? subscription.durationType : 'months';
    List<String> features = isEdit ? List.from(subscription.features) : [];
    final featureController = TextEditingController();
    bool isPopular = isEdit ? subscription.popular : false;
    bool isActive = isEdit ? subscription.isActive : true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(isEdit ? 'Edit Subscription Plan' : 'Add Subscription Plan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Plan Name',
                    hintText: 'e.g., Basic, Premium, Gold',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price (₹)',
                    hintText: 'Enter price',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration',
                          hintText: 'e.g., 1, 3, 6, 12',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: durationType,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: const [
                          DropdownMenuItem(value: 'days', child: Text('Days')),
                          DropdownMenuItem(value: 'months', child: Text('Months')),
                          DropdownMenuItem(value: 'years', child: Text('Years')),
                        ],
                        onChanged: (value) => setState(() => durationType = value!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Plan description',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: discountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Discount % (optional)',
                    hintText: 'e.g., 10, 20',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: maxOrdersController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Max Orders (optional)',
                    hintText: 'Leave empty for unlimited',
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Features:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: featureController,
                        decoration: const InputDecoration(
                          hintText: 'Add a feature',
                        ),
                        onSubmitted: (value) {
                          if (value.isNotEmpty) {
                            setState(() {
                              features.add(value);
                              featureController.clear();
                            });
                          }
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        if (featureController.text.isNotEmpty) {
                          setState(() {
                            features.add(featureController.text);
                            featureController.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: features.map((feature) => Chip(
                    label: Text(feature),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () => setState(() => features.remove(feature)),
                  )).toList(),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Mark as Popular'),
                  value: isPopular,
                  onChanged: (value) => setState(() => isPopular = value),
                ),
                SwitchListTile(
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (value) => setState(() => isActive = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty || priceController.text.isEmpty || durationController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill in required fields')),
                  );
                  return;
                }

                final newSubscription = Subscription(
                  id: isEdit ? subscription.id : '',
                  name: nameController.text,
                  price: double.tryParse(priceController.text) ?? 0,
                  duration: int.tryParse(durationController.text) ?? 1,
                  durationType: durationType,
                  description: descriptionController.text.isEmpty ? null : descriptionController.text,
                  features: features,
                  popular: isPopular,
                  isActive: isActive,
                  discountPercentage: double.tryParse(discountController.text) ?? 0,
                  maxOrders: maxOrdersController.text.isEmpty ? null : int.tryParse(maxOrdersController.text),
                );

                final provider = context.read<SubscriptionProvider>();
                bool success;
                if (isEdit) {
                  success = await provider.updateSubscription(subscription.id, newSubscription);
                } else {
                  success = await provider.createSubscription(newSubscription);
                }

                if (success && mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isEdit ? 'Plan updated successfully' : 'Plan created successfully')),
                  );
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(provider.error ?? 'Operation failed')),
                  );
                }
              },
              child: Text(isEdit ? 'Update' : 'Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(Subscription subscription) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subscription Plan'),
        content: Text('Are you sure you want to delete "${subscription.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await context.read<SubscriptionProvider>().deleteSubscription(subscription.id);
              if (mounted) {
                Navigator.pop(context);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Plan deleted successfully')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.read<SubscriptionProvider>().error ?? 'Delete failed')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _togglePopular(Subscription subscription) async {
    final updated = Subscription(
      id: subscription.id,
      name: subscription.name,
      price: subscription.price,
      duration: subscription.duration,
      durationType: subscription.durationType,
      description: subscription.description,
      features: subscription.features,
      popular: !subscription.popular,
      isActive: subscription.isActive,
      discountPercentage: subscription.discountPercentage,
      maxOrders: subscription.maxOrders,
    );
    await context.read<SubscriptionProvider>().updateSubscription(subscription.id, updated);
  }

  void _toggleActive(Subscription subscription) async {
    final updated = Subscription(
      id: subscription.id,
      name: subscription.name,
      price: subscription.price,
      duration: subscription.duration,
      durationType: subscription.durationType,
      description: subscription.description,
      features: subscription.features,
      popular: subscription.popular,
      isActive: !subscription.isActive,
      discountPercentage: subscription.discountPercentage,
      maxOrders: subscription.maxOrders,
    );
    await context.read<SubscriptionProvider>().updateSubscription(subscription.id, updated);
  }

  Widget _buildGlobalPriceCard(bool isDark) {
    return Consumer<SubscriptionProvider>(
      builder: (context, provider, _) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.currency_rupee_rounded, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Global Subscription Price', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : AppColors.textDark)),
                    const SizedBox(height: 2),
                    Text('Current Amount: ₹${provider.subscriptionAmount.toStringAsFixed(0)}', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showEditAmountDialog(provider),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text('Edit Amount'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditAmountDialog(SubscriptionProvider provider) {
    final controller = TextEditingController(text: provider.subscriptionAmount.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Subscription Amount'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Amount (₹)',
            prefixIcon: const Icon(Icons.currency_rupee_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(controller.text.trim()) ?? 149.0;
              final success = await provider.updateSubscriptionAmount(val);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Subscription amount updated to ₹$val' : 'Failed to update amount'),
                    backgroundColor: success ? Colors.green : Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
