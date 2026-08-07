class UserModel {
  int? id;

  // Common Fields
  String name;
  String email;
  String mobile;
  String password;
  String role;

  // Admin Fields
  String? societyName;
  String? secretaryId;

  // Resident Fields
  String? flatNo;
  String? wing;

  // Security Guard Fields
  String? employeeId;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.password,
    required this.role,
    this.societyName,
    this.secretaryId,
    this.flatNo,
    this.wing,
    this.employeeId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'mobile': mobile,
      'password': password,
      'role': role,
      'societyName': societyName,
      'secretaryId': secretaryId,
      'flatNo': flatNo,
      'wing': wing,
      'employeeId': employeeId,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      email: map['email'],
      mobile: map['mobile'],
      password: map['password'],
      role: map['role'],
      societyName: map['societyName'],
      secretaryId: map['secretaryId'],
      flatNo: map['flatNo'],
      wing: map['wing'],
      employeeId: map['employeeId'],
    );
  }
}