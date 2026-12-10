class ProductModel {
  final String id;
  final String pname;
  final double dprice; // Original Display Price
  final double fprice; // Final Discounted Price
  int quantity; // Available Stock Quantity (mutable for dynamic stock reduction)
  final String pimage;
  int selectedQuantity; // User selected quantity for order

  ProductModel({
    required this.id,
    required this.pname,
    required this.dprice,
    required this.fprice,
    required this.quantity,
    required this.pimage,
    this.selectedQuantity = 1,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString()) ?? 0;
    }

    String imageUrl = json['pimage']?.toString() ?? '';
    // Fix truncated URLs if any from backend
    if (imageUrl.isNotEmpty && !imageUrl.endsWith('.jpg') && !imageUrl.endsWith('.png') && !imageUrl.endsWith('.jpeg')) {
      if (imageUrl.contains('product_images/')) {
        imageUrl = '$imageUrl.jpg';
      }
    }

    return ProductModel(
      id: json['id']?.toString() ?? '',
      pname: json['pname']?.toString() ?? 'Unnamed Product',
      dprice: parseDouble(json['dprice']),
      fprice: parseDouble(json['fprice']),
      quantity: parseInt(json['quantity']),
      pimage: imageUrl,
      selectedQuantity: 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pname': pname,
      'dprice': dprice,
      'fprice': fprice,
      'quantity': quantity,
      'pimage': pimage,
    };
  }

  double get discountAmount => dprice > fprice ? (dprice - fprice) : 0.0;

  double get discountPercentage => dprice > 0 && dprice > fprice
      ? (((dprice - fprice) / dprice) * 100)
      : 0.0;

  double get totalFinalPrice => fprice * selectedQuantity;
  double get totalDisplayPrice => dprice * selectedQuantity;
}
