import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../models/kitchen_models.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';

class ShoppingScreen extends StatefulWidget {
  final bool isEmbedded;
  
  const ShoppingScreen({super.key, this.isEmbedded = false});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final Set<String> _checkedItems = {};

  void _toggleItem(String material) {
    setState(() {
      if (_checkedItems.contains(material)) {
        _checkedItems.remove(material);
      } else {
        _checkedItems.add(material);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final store = context.watch<KitchenStore>();

    final shoppingState = store.shoppingAsync;
    List<KShoppingItem> items = [];
    if (shoppingState case AsyncData(value: final list)) {
      items = list;
    }

    return Scaffold(
      backgroundColor: isDark ? kSurface00 : kLightBg,
      body: Stack(
        children: [
          // Ambient Glow
          Positioned(
            top: -50,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? kNeonViolet.withValues(alpha: 0.1) : kNeonViolet.withValues(alpha: 0.15),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? kNeonViolet.withValues(alpha: 0.1) : kNeonViolet.withValues(alpha: 0.15),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 10),
                  child: Row(
                    children: [
                      if (!widget.isEmbedded) ...[
                        IconButton(
                          icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white : kTextPrimLight),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        'Shopping List',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : kTextPrimLight,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // List
                Expanded(
                  child: shoppingState is AsyncLoading 
                    ? const Center(child: CircularProgressIndicator(color: kNeonViolet))
                    : items.isEmpty
                      ? _buildEmptyState(isDark)
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            return _buildShoppingItem(items[index], isDark);
                          },
                        ),
                ),

                // Footer CTA
                if (items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? kSurface01.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.9),
                      border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: InkWell(
                        onTap: () {
                          // Mock order action
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Connecting to Local Grocer...')),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: kVioletGradient,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: kNeonViolet.withValues(alpha: 0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Text(
                              'Order with Local Grocer',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Add custom item logic
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Custom items are coming soon...!!!!')),
          );
        },
        backgroundColor: kNeonCyan,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_basket_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
          const SizedBox(height: 16),
          Text(
            'You\'re fully stocked!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark ? kTextSecDark : kTextSecLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShoppingItem(KShoppingItem item, bool isDark) {
    final isChecked = _checkedItems.contains(item.material);
    final toBuyGrams = item.targetGrams - item.currentGrams;
    
    return GestureDetector(
      onTap: () => _toggleItem(item.material),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isChecked
              ? (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05))
              : (isDark ? kSurface01 : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isChecked
                ? Colors.transparent
                : (isDark ? Colors.white10 : Colors.black12),
          ),
          boxShadow: isChecked ? [] : [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            // Checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isChecked ? kNeonCyan : Colors.transparent,
                border: Border.all(
                  color: isChecked ? kNeonCyan : (isDark ? Colors.white30 : Colors.black38),
                  width: 2,
                ),
              ),
              child: isChecked
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 16),
            
            // Text Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isChecked 
                          ? (isDark ? Colors.white30 : Colors.black38) 
                          : (isDark ? Colors.white : kTextPrimLight),
                      decoration: isChecked ? TextDecoration.lineThrough : null,
                    ),
                    child: Text(item.material),
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isChecked 
                          ? (isDark ? Colors.white24 : Colors.black26) 
                          : (isDark ? kTextSecDark : kTextSecLight),
                    ),
                    child: Text('Need: ${formatWeight(toBuyGrams)}  •  Have: ${formatWeight(item.currentGrams)}'),
                  ),
                ],
              ),
            ),
            
            // Urgency Badge
            if (!isChecked)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.urgency == 'Critical' 
                      ? kNeonRed.withValues(alpha: 0.15)
                      : kNeonViolet.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.urgency,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: item.urgency == 'Critical' ? kNeonRed : kNeonViolet,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
