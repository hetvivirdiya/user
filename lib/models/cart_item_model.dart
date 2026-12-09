import 'product_model.dart';

class CartItem {
  final ProductModel product;
  int quantity;

  CartItem({
    required this.product,
    required this.quantity,
  });

  double get unitDisplayPrice => product.dprice;
  double get unitFinalPrice => product.fprice;

  double get totalDisplayPrice => unitDisplayPrice * quantity;
  double get totalFinalPrice => unitFinalPrice * quantity;
  double get totalSavings => (unitDisplayPrice - unitFinalPrice) * quantity;
}
