import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../models/kitchen_models.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';
import '../widgets/figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          SafeArea(
            top: !widget.isEmbedded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Hide when embedded in Inventory Tab)
                if (!widget.isEmbedded)
                  Padding(
                    padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 20.h, bottom: 10.h),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white : kTextPrimLight, size: 24.sp),
                          onPressed: () => Navigator.pop(context),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          'Shopping List',
                          style: TextStyle(
                            fontSize: 24.sp,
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
                    ? const Center(child: CircularProgressIndicator(color: kFigmaTerracotta))
                    : items.isEmpty
                      ? _buildEmptyState(isDark)
                      : ListView.builder(
                          padding: EdgeInsets.only(
                            top: widget.isEmbedded ? 210.h : 10.h, 
                            bottom: 100.h, 
                            left: 20.w, 
                            right: 20.w
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            return _buildShoppingItem(items[index], isDark);
                          },
                        ),
                ),

                // Footer CTA
                if (items.isNotEmpty)
                  Container(
                    padding: EdgeInsets.all(24.w),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: FigmaPrimaryButton(
                        text: 'Order with Local Grocer',
                        onPressed: () {
                          // Mock order action
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Connecting to Local Grocer...')),
                          );
                        },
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
        backgroundColor: kFigmaSage,
        child: Icon(Icons.add_rounded, color: kFigmaWhite, size: 28.sp),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_basket_outlined, size: 64.sp, color: isDark ? Colors.white24 : Colors.black12),
          SizedBox(height: 16.h),
          Text(
            'You\'re fully stocked!',
            style: TextStyle(
              fontSize: 18.sp,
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
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isChecked
              ? (isDark ? kFigmaDarkElevated : kFigmaCream2)
              : (isDark ? kFigmaDarkCard : kFigmaWhite),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isChecked
                ? Colors.transparent
                : (isDark ? kFigmaDarkLine : kFigmaLine),
          ),
          boxShadow: isChecked ? [] : [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 16.r,
              offset: Offset(0, 8.h),
            )
          ],
        ),
        child: Row(
          children: [
            // Checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28.w,
              height: 28.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isChecked ? kFigmaTerracotta : Colors.transparent,
                border: Border.all(
                  color: isChecked ? kFigmaTerracotta : (isDark ? Colors.white30 : kFigmaLine),
                  width: 2.w,
                ),
              ),
              child: isChecked
                  ? Icon(Icons.check_rounded, size: 18.sp, color: kFigmaWhite)
                  : null,
            ),
            SizedBox(width: 16.w),
            
            // Text Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: GoogleFonts.fraunces(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: isChecked 
                          ? (isDark ? Colors.white30 : Colors.black38) 
                          : (isDark ? kFigmaWhite : kFigmaCharcoal),
                      decoration: isChecked ? TextDecoration.lineThrough : null,
                    ),
                    child: Text(item.material),
                  ),
                  SizedBox(height: 4.h),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: GoogleFonts.workSans(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: isChecked 
                          ? (isDark ? Colors.white24 : Colors.black26) 
                          : (isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft),
                    ),
                    child: Text('Need: ${formatWeight(toBuyGrams, compact: true)} • Have: ${formatWeight(item.currentGrams, compact: true)}'),
                  ),
                ],
              ),
            ),
            
            // Urgency Badge
            if (!isChecked)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: item.urgency == 'Critical' 
                      ? kFigmaDanger.withValues(alpha: 0.1)
                      : kFigmaSage.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  item.urgency.toUpperCase(),
                  style: GoogleFonts.workSans(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: item.urgency == 'Critical' ? kFigmaDanger : kFigmaSage,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
