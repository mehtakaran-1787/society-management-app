import '../database/database_helper.dart';
import '../models/user_model.dart';

enum AdminSection {
  residents,
  securityGuards,
  complaints,
  maintenance,
  notices,
  events,
  visitors,
}

class AdminDataService {
  final DatabaseHelper _database = DatabaseHelper.instance;

  String getTableName(AdminSection section) {
    switch (section) {
      case AdminSection.complaints:
        return 'complaints';
      case AdminSection.maintenance:
        return 'maintenance_records';
      case AdminSection.notices:
        return 'notices';
      case AdminSection.events:
        return 'events';
      case AdminSection.visitors:
        return 'visitors';
      case AdminSection.residents:
      case AdminSection.securityGuards:
        throw ArgumentError('People are stored in the users table.');
    }
  }

  Future<List<Map<String, dynamic>>> getRecords(
    AdminSection section,
    String societyName,
  ) {
    if (section == AdminSection.residents) {
      return _getResidents(societyName);
    }
    if (section == AdminSection.securityGuards) {
      return _database.getUsersByRoleAndSociety('Security Guard', societyName);
    }
    if (section == AdminSection.complaints) {
      return _getComplaints(societyName);
    }
    if (section == AdminSection.maintenance) {
      return _getMaintenanceRecords(societyName);
    }
    return _database.getAdminRecords(getTableName(section), societyName);
  }

  Future<List<Map<String, dynamic>>> _getComplaints(String societyName) async {
    final results = await _database.getAdminRecords('complaints', societyName);
    final residents = await _database.getUsersByRoleAndSociety(
      'Resident',
      societyName,
    );
    final wingsByResident = {
      for (final resident in residents)
        '${'${resident['name']}'.trim().toLowerCase()}|'
                '${'${resident['flatNo'] ?? ''}'.trim().toLowerCase()}':
            resident['wing'],
    };

    return [
      for (final complaint in results)
        {
          ...complaint,
          if ('${complaint['wing'] ?? ''}'.trim().isEmpty)
            'wing':
                wingsByResident['${'${complaint['residentName'] ?? ''}'.trim().toLowerCase()}|'
                    '${'${complaint['flatNo'] ?? ''}'.trim().toLowerCase()}'],
        },
    ];
  }

  Future<List<Map<String, dynamic>>> _getMaintenanceRecords(
    String societyName,
  ) async {
    final residents = await _getResidents(societyName);
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final month = '${months[now.month - 1]} ${now.year}';

    final paidHistoryRecords = [
      for (var monthIndex = 0; monthIndex < now.month - 1; monthIndex++)
        for (final resident in residents)
          {
            'residentName': resident['name'],
            'flatNo': resident['flatNo'] ?? '',
            'month': '${months[monthIndex]} ${now.year}',
            'amount': 2500.0,
            'paidAt': _generatedHistoryPaidAt(resident, monthIndex, now.year),
          },
    ];
    await _database.upsertPaidMaintenanceRecords(
      societyName,
      paidHistoryRecords,
    );

    await _database.insertMaintenanceRecordsIfMissing(societyName, month, [
      for (var index = 0; index < residents.length; index++)
        {
          'residentName': residents[index]['name'],
          'flatNo': residents[index]['flatNo'] ?? '',
          'amount': 2500.0,
          'status': index.isEven ? 'Paid' : 'Pending',
          'paidAt': index.isEven ? DateTime.now().toIso8601String() : null,
        },
    ]);
    final maintenanceRecords = await _database.getAdminRecords(
      'maintenance_records',
      societyName,
    );
    final wingsByFlat = {
      for (final resident in residents)
        '${resident['name']}|${resident['flatNo']}':
            '${resident['wing'] ?? ''}',
    };
    return [
      for (final record in maintenanceRecords)
        {
          ...record,
          'wing': wingsByFlat['${record['residentName']}|${record['flatNo']}'],
        },
    ];
  }

  String _generatedHistoryPaidAt(
    Map<String, dynamic> resident,
    int monthIndex,
    int year,
  ) {
    final month = monthIndex + 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    var seed = month;
    for (final unit
        in '${resident['name']}|${resident['flatNo'] ?? ''}'.codeUnits) {
      seed = (seed * 31 + unit) % 2147483647;
    }
    final day = seed % daysInMonth + 1;
    return DateTime(year, month, day, 12).toIso8601String();
  }

  Future<List<Map<String, dynamic>>> _getResidents(String societyName) async {
    final societyKey = societyName
        .trim()
        .toLowerCase()
        .codeUnits
        .map((unit) => unit.toRadixString(16).padLeft(4, '0'))
        .join();
    const additionalFirstNames = [
      'Ishita',
      'Dhruv',
      'Kavya',
      'Arjun',
      'Nisha',
      'Kabir',
      'Saanvi',
      'Aditya',
      'Tanvi',
      'Yash',
      'Meera',
      'Dev',
      'Avni',
      'Neel',
      'Riya',
      'Kunal',
      'Aditi',
      'Om',
      'Myra',
      'Reyansh',
      'Diya',
      'Harsh',
      'Ira',
      'Vihaan',
      'Pooja',
      'Lakshya',
      'Tara',
      'Siddharth',
      'Radhika',
      'Parth',
      'Jhanvi',
      'Arnav',
      'Esha',
      'Manav',
      'Trisha',
    ];
    const surnames = [
      'Kapoor',
      'Reddy',
      'Kulkarni',
      'Bose',
      'Nair',
      'Chauhan',
      'Malhotra',
    ];
    final residents = <Map<String, dynamic>>[
      {
        'name': 'Aarav Mehta',
        'email': 'aarav@gmail.com',
        'legacyEmail': 'aarav.mehta.$societyKey@example.invalid',
        'mobile': '9874316205',
        'password': '',
        'flatNo': '101',
        'wing': 'A',
        'memberCount': 4,
        'profileImagePath': 'assets/demo_residents/aarav.png',
      },
      {
        'name': 'Priya Sharma',
        'email': 'priya@gmail.com',
        'legacyEmail': 'priya.sharma.$societyKey@example.invalid',
        'mobile': '8462097531',
        'password': '',
        'flatNo': '204',
        'wing': 'B',
        'memberCount': 2,
      },
      {
        'name': 'Rohan Patel',
        'email': 'rohan@gmail.com',
        'legacyEmail': 'rohan.patel.$societyKey@example.invalid',
        'mobile': '7650281943',
        'password': '',
        'flatNo': '305',
        'wing': 'A',
        'memberCount': 3,
        'profileImagePath': 'assets/demo_residents/rohan.png',
      },
      {
        'name': 'Ananya Iyer',
        'email': 'ananya@gmail.com',
        'legacyEmail': 'ananya.iyer.$societyKey@example.invalid',
        'mobile': '6385172049',
        'password': '',
        'flatNo': '402',
        'wing': 'C',
        'memberCount': 1,
      },
      {
        'name': 'Vikram Desai',
        'email': 'vikram@gmail.com',
        'legacyEmail': 'vikram.desai.$societyKey@example.invalid',
        'mobile': '9127463850',
        'password': '',
        'flatNo': '503',
        'wing': 'B',
        'memberCount': 5,
        'profileImagePath': 'assets/demo_residents/vikram.png',
      },
      ...List.generate(additionalFirstNames.length, (index) {
        final firstName = additionalFirstNames[index];
        final mobileSuffix = (381791153 + index * 104729) % 1000000000;
        final profileImages = [
          'assets/demo_residents/aarav.png',
          'assets/demo_residents/rohan.png',
          'assets/demo_residents/vikram.png',
        ];
        return {
          'name': '$firstName ${surnames[index % surnames.length]}',
          'email': '${firstName.toLowerCase()}@gmail.com',
          'mobile':
              '${[9, 8, 7, 6][index % 4]}${mobileSuffix.toString().padLeft(9, '0')}',
          'password': '',
          'flatNo': (601 + index).toString(),
          'wing': String.fromCharCode(65 + index % 4),
          'memberCount': 3 + index % 3,
          if (index % 7 == 0)
            'profileImagePath': profileImages[index % profileImages.length],
        };
      }),
    ];
    await _database.insertResidentsIfMissing(societyName, residents);
    return _database.getUsersByRoleAndSociety('Resident', societyName);
  }

  Future<void> saveRecord(
    AdminSection section,
    String societyName,
    Map<String, dynamic> values, {
    int? id,
  }) async {
    if (section == AdminSection.residents ||
        section == AdminSection.securityGuards) {
      final isResident = section == AdminSection.residents;
      final user = UserModel(
        id: id,
        name: values['name'] as String,
        email: values['email'] as String,
        mobile: values['mobile'] as String,
        password: values['password'] as String,
        role: isResident ? 'Resident' : 'Security Guard',
        societyName: societyName,
        flatNo: isResident ? values['flatNo'] as String? : null,
        wing: isResident ? values['wing'] as String? : null,
        memberCount: isResident ? values['memberCount'] as int : 1,
        employeeId: isResident ? null : values['employeeId'] as String?,
        profileImagePath: values['profileImagePath'] as String?,
      );
      if (id == null) {
        final existingUsers = await _database.getUserByEmail(user.email);
        if (existingUsers.isNotEmpty) {
          throw StateError('That email address is already registered.');
        }
        await _database.insertUser(user.toMap());
      } else {
        final existingUsers = await _database.getUserByEmail(user.email);
        if (existingUsers.any((existing) => existing['id'] != id)) {
          throw StateError('That email address is already registered.');
        }
        await _database.updateUser(user);
      }
      return;
    }

    final recordValues = {
      ...values,
      'societyName': societyName,
      if (id == null) 'createdAt': DateTime.now().toIso8601String(),
    };
    final table = getTableName(section);
    if (id == null) {
      await _database.insertAdminRecord(table, recordValues);
    } else {
      final changed = await _database.updateAdminRecord(
        table,
        recordValues,
        id,
        societyName,
      );
      if (changed != 1) {
        throw StateError('The record could not be updated.');
      }
    }
  }

  Future<void> recordActivity({
    required String societyName,
    required String title,
    required String message,
  }) {
    return _database.insertActivityNotification(
      societyName: societyName,
      title: title,
      message: message,
    );
  }

  Future<List<Map<String, dynamic>>> getActivityNotifications(
    String societyName,
  ) {
    return _database.getActivityNotifications(societyName);
  }

  Future<int> deleteActivityNotification(int id, String societyName) {
    return _database.deleteActivityNotification(id, societyName);
  }

  Future<int> deleteAllActivityNotifications(String societyName) {
    return _database.deleteAllActivityNotifications(societyName);
  }

  Future<int> getUnreadActivityNotificationCount(String societyName) {
    return _database.getUnreadActivityNotificationCount(societyName);
  }

  Future<void> markActivityNotificationsRead(String societyName) {
    return _database.markActivityNotificationsRead(societyName);
  }

  Future<void> submitComplaint({
    required UserModel user,
    required String title,
    required String category,
    required String description,
    String? imagePath,
  }) async {
    final societyName = user.societyName?.trim().isNotEmpty == true
        ? user.societyName!.trim()
        : 'Society';
    await _database.insertAdminRecord('complaints', {
      'societyName': societyName,
      'residentName': user.name,
      'flatNo': user.flatNo?.trim().isNotEmpty == true
          ? user.flatNo!.trim()
          : 'N/A',
      'wing': user.wing?.trim().isNotEmpty == true ? user.wing!.trim() : null,
      'title': title.trim(),
      'category': category,
      'details': description.trim(),
      'imagePath': imagePath,
      'status': 'Open',
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> deleteRecord(
    AdminSection section,
    int id,
    String societyName,
  ) async {
    if (section == AdminSection.securityGuards) {
      throw StateError('Security guard records are view-only.');
    }

    final deleted = section == AdminSection.residents
        ? await _database.deleteResident(id, societyName)
        : await _database.deleteAdminRecord(
            getTableName(section),
            id,
            societyName,
          );
    if (deleted != 1) {
      throw StateError('The record could not be deleted.');
    }
  }
}
