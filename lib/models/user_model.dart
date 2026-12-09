class UserModel {
  final String name;
  final String email;
  final String password;
  final String mobileno;

  UserModel({
    required this.name,
    required this.email,
    required this.password,
    required this.mobileno,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'password': password,
      'mobileno': mobileno,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      mobileno: json['mobileno']?.toString() ?? json['mobile']?.toString() ?? '',
    );
  }
}
