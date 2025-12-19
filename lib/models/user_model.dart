import 'package:cloud_firestore/cloud_firestore.dart';

class FixeoUser {
  final String uid;
  final String email;
  final String? displayName;
  final String? phone; 
  final String role; // 'client' ou 'artisan'
  final String accountStatus; // 'active', 'deleted', 'banned'
  final FixeoAddress? defaultAddress;

  FixeoUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.phone,
    required this.role,
    this.accountStatus = 'active',
    this.defaultAddress,
  });

  // Cette fonction sert à transformer les données brutes de Firebase en un objet propre
  factory FixeoUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) throw Exception("Document vide");

    return FixeoUser(
      uid: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'],
      phone: data['phone'],
      role: data['role'] ?? 'client',
      accountStatus: data['account_status'] ?? 'active',
      defaultAddress: data['defaultAddress'] != null
          ? FixeoAddress.fromMap(data['defaultAddress'])
          : null,
    );
  }

  // Cette fonction sert à envoyer nos données propres vers Firebase
  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'phone': phone,
      if (defaultAddress != null) 'defaultAddress': defaultAddress!.toMap(),
    };
  }
}

// Un petit modèle pour gérer l'adresse proprement
class FixeoAddress {
  final String fullAddress;
  final String zip;
  final String city;

  FixeoAddress({required this.fullAddress, required this.zip, required this.city});

  factory FixeoAddress.fromMap(Map<String, dynamic> map) {
    return FixeoAddress(
      fullAddress: map['full_address'] ?? '',
      zip: map['zip'] ?? '',
      city: map['city'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'full_address': fullAddress,
      'zip': zip,
      'city': city,
    };
  }
}