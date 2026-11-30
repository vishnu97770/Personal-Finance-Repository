import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({required this.id, required this.email, required this.username});

  final int id;
  final String email;
  final String username;

  /// Shown when the username is blank (older accounts).
  String get displayName => username.isNotEmpty ? username : email.split('@').first;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    final letters = parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join();
    return letters.isEmpty ? '?' : letters.toUpperCase();
  }

  AppUser copyWith({String? username}) =>
      AppUser(id: id, email: email, username: username ?? this.username);

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.email == email && other.username == username;

  @override
  int get hashCode => Object.hash(id, email, username);
}
