import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../theme/app_theme.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final int selectedQuantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onTap;
  final VoidCallback onQuickBill;

  const ProductCard({
    super.key,
    required this.product,
    required this.selectedQuantity,
    required this.onQuantityChanged,
    required this.onTap,
    required this.onQuickBill,
  });

  @override
  Widget build(BuildContext context) {
    // Automatically calculate remaining stock based on selected quantity
    final int remainingStock =
        (product.quantity - selectedQuantity).clamp(0, product.quantity);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Product Image with Fallback
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: product.pimage.isNotEmpty
                      ? Image.network(
                          product.pimage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 40,
                                color: AppTheme.primaryLight,
                              ),
                            );
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            );
                          },
                        )
                      : const Center(
                          child: Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                            color: AppTheme.primaryLight,
                          ),
                        ),
                ),
              ),

              const SizedBox(width: 14),

              // Details Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Name
                    Text(
                      product.pname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Prices: Display Price (dprice) & Final Price (fprice)
                    Row(
                      children: [
                        if (product.dprice > product.fprice) ...[
                          Text(
                            '₹${product.dprice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          '₹${product.fprice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.success,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    // Stock Quantity Badge (Automatically reduces as quantity increases)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: remainingStock > 0
                            ? AppTheme.primaryLight.withValues(alpha: 0.1)
                            : Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Stock: $remainingStock',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: remainingStock > 0
                              ? AppTheme.primary
                              : AppTheme.danger,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Quantity Counter + Generate Bill Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Increment/Decrement Selector
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: selectedQuantity > 1
                                    ? () => onQuantityChanged(selectedQuantity - 1)
                                    : null,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(10),
                                  bottomLeft: Radius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Icon(
                                    Icons.remove,
                                    size: 18,
                                    color: selectedQuantity > 1
                                        ? AppTheme.textPrimary
                                        : Colors.grey,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  '$selectedQuantity',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: selectedQuantity < product.quantity
                                    ? () => onQuantityChanged(selectedQuantity + 1)
                                    : null,
                                borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(10),
                                  bottomRight: Radius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: selectedQuantity < product.quantity
                                        ? AppTheme.primary
                                        : Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Quick Bill Button
                        ElevatedButton.icon(
                          onPressed: onQuickBill,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.receipt_long, size: 16),
                          label: const Text(
                            'Bill',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
