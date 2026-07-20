import 'package:sqflite/sqflite.dart';
import '../database/db_users.dart';

class User {
  final String uuid;
  final String name;
  final String email;
  final bool isSystem;

  User({
    required this.uuid,
    required this.name,
    required this.email,
    required this.isSystem,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'name': name,
      'email': email,
      'is_system': isSystem ? 1 : 0,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uuid: map['uuid'],
      name: map['name'],
      email: map['email'],
      isSystem: map['is_system'] == 1,
    );
  }
}

class UsersModel {
  final _dbUsers = DBUsers();

  Future<void> insertUser(
    String uuid,
    String name,
    String email,
    Database? db,
  ) async {
    await _dbUsers.insertUser(uuid, name, email, false, db);
  }

  Future<void> initializeSystemData(Database db) async {
    // No system users to initialize
  }

  Future<List<User>> getAllUsers() async {
    final List<Map<String, dynamic>> maps = await _dbUsers.getAllUsers();
    return maps.map((map) => User.fromMap(map)).toList();
  }

  Future<List<User>> getDeletedUsers() async {
    final List<Map<String, dynamic>> maps = await _dbUsers.getDeletedUsers();
    return maps.map((map) => User.fromMap(map)).toList();
  }

  Future<void> deleteUser(String uuid) async {
    await _dbUsers.deleteUser(uuid);
  }

  Future<void> restoreUser(String uuid) async {
    await _dbUsers.restoreUser(uuid);
  }
}
