import 'package:cloud_firestore/cloud_firestore.dart';

class Demande {
  final String id;
  final String clientId;
  final String? artisanId;
  final String status; // pending, accepted, completed, paid, closed, canceled
  final String category;
  final String title;
  final String description;
  final DateTime createdAt;

  Demande({
    required this.id,
    required this.clientId,
    this.artisanId,
    required this.status,
    required this.category,
    required this.title,
    required this.description,
    required this.createdAt,
  });

  // Convertit les données Firebase en objet Demande utilisable dans l'app
  factory Demande.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Demande(
      id: doc.id,
      clientId: data['client_id'] ?? '',
      artisanId: data['artisan_id'],
      status: data['status'] ?? 'pending',
      category: data['category'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }
}