// ============================================================================
// models/user_model.dart — PERFIL DO UTILIZADOR
// Representa o documento users/{userId} no Firestore (como no Lab 6,
// Task 6, e na estrutura do enunciado: users/{userId}/profile).
// Guarda os dados da conta ligados ao UID do Firebase Auth.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart'; // Para o tipo Timestamp

class UserModel {
  final String uid; // O mesmo UID do Firebase Auth (é o ID do documento)
  final String email;
  final String displayName;
  final String photoUrl;
  final String provider; // Método de login: 'Email/Password' ou 'Google'
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.photoUrl = '',
    required this.provider,
    required this.createdAt,
  });

  // FIRESTORE -> DART
  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      provider: data['provider'] ?? 'Email/Password',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // DART -> FIRESTORE (o uid não vai no Map: é o nome do documento)
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'provider': provider,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
