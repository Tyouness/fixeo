import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'chat_page.dart';

class ConversationsPage extends StatelessWidget {
  const ConversationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          "Messages",
          style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // On récupère les demandes où l'utilisateur est présent (client ou artisan)
        // et où un message a déjà été envoyé (lastMessageTime != null)
        stream: FirebaseFirestore.instance
            .collection('demandes')
            .where('lastMessageTime', isNull: false) 
            .orderBy('lastMessageTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // --- ✅ GESTION DES ERREURS SIMPLIFIÉE ---
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Impossible de charger vos messages pour le moment.",
                style: GoogleFonts.inter(color: Colors.grey),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Filtrage local pour la V1 (pour éviter les index complexes Firestore)
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['client_id'] == uid || data['artisan_id'] == uid || data['proposed_artisan_id'] == uid;
          }).toList();

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline_rounded, size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text("Aucune conversation", style: GoogleFonts.inter(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 80),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final id = docs[index].id;
              
              // --- 🕵️ LOGIQUE D'ANONYMAT ---
              // On affiche le pseudo au lieu du nom réel ou de l'email
              bool isClient = data['client_id'] == uid;
              String nomAffiche = isClient 
                  ? (data['proposed_artisan_pseudo'] ?? data['proposed_artisan_name'] ?? "Artisan") 
                  : (data['client_pseudo'] ?? "Client");
              
              String lastMsg = data['lastMessage'] ?? "";
              Timestamp? time = data['lastMessageTime'] as Timestamp?;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: isClient ? Colors.orange.shade100 : Colors.blue.shade100,
                  radius: 28,
                  child: Icon(
                    isClient ? Icons.handyman_rounded : Icons.person_rounded,
                    color: isClient ? Colors.orange : Colors.blue,
                  ),
                ),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        nomAffiche, // ✅ Affiche le pseudonyme anonyme
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (time != null)
                      Text(
                        _formatTime(time),
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      data['title'] ?? 'Chantier',
                      style: const TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lastMsg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontStyle: lastMsg.contains("bloqué") ? FontStyle.italic : FontStyle.normal
                      ),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatPage(
                        demandeId: id,
                        titreChantier: data['title'] ?? 'Chat',
                        // ✅ On passe le pseudo pour le titre du chat
                        emailDestinataire: isClient 
                            ? (data['proposed_artisan_pseudo'] ?? "Artisan") 
                            : (data['client_pseudo'] ?? "Client"),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(Timestamp ts) {
    DateTime dt = ts.toDate();
    final now = DateTime.now();
    if (now.difference(dt).inDays == 0) {
      return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    }
    return "${dt.day}/${dt.month}";
  }
}