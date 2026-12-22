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
  int memberCount;

  // Security Guard Fields
  String? employeeId;
  String? profileImagePath;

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
    this.memberCount = 1,
    this.employeeId,
    this.profileImagePath,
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
      'memberCount': memberCount,
      'employeeId': employeeId,
      'profileImagePath': profileImagePath,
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
      memberCount: (map['memberCount'] as num?)?.toInt() ?? 1,
      employeeId: map['employeeId'],
      profileImagePath: map['profileImagePath'],
    );
  }
}
