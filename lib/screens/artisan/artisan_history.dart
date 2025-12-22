import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../chat_page.dart';
// ✅ AJOUT DE L'IMPORT POUR LES DÉTAILS
import 'demande_detail_artisan.dart'; 

class ArtisanHistoryPage extends StatelessWidget {
  const ArtisanHistoryPage({super.key});

  // 1. CALCUL DU TEMPS RELATIF
  String _calculerDuree(Timestamp? timestamp) {
    if (timestamp == null) return "Date inconnue";
    final now = DateTime.now();
    final difference = now.difference(timestamp.toDate());

    if (difference.inMinutes < 1) return "À l'instant";
    if (difference.inMinutes < 60) return "Il y a ${difference.inMinutes} min";
    if (difference.inHours < 24) return "Il y a ${difference.inHours} h";
    return "Il y a ${difference.inDays} jours";
  }

  // 2. APPEL SÉCURISÉ
  Future<void> appelerClient(BuildContext context, String phone, String demandeId) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phone);
    
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
      
      await FirebaseFirestore.instance.collection('logs_appels').add({
        'demande_id': demandeId,
        'artisan_id': FirebaseAuth.instance.currentUser?.uid,
        'heure_appel': Timestamp.now(),
        'action': 'appel_sortant',
      });
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Impossible de lancer l'appel.")));
      }
    }
  }

  // 3. CLÔTURE (COMPTE-RENDU)
  Future<void> afficherDialogFinChantier(BuildContext context, String id) async {
    final rapportController = TextEditingController();

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text("Fin de chantier", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Merci de décrire brièvement votre intervention.", style: GoogleFonts.inter(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 15),
              TextField(
                controller: rapportController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: "Ex: Remplacement du joint effectué...",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
            ElevatedButton(
              onPressed: () async {
                if (rapportController.text.length < 5) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Rapport trop court.")));
                  return;
                }
                
                await FirebaseFirestore.instance.collection('demandes').doc(id).update({
                  'status': 'completed', 
                  'completionReport': rapportController.text,
                  'completedAt': Timestamp.now(),
                });
                
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Chantier terminé !"), backgroundColor: Colors.green));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
              child: const Text("Valider et Clôturer"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final primaryColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Mes Chantiers", style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600, fontSize: 18)),
        backgroundColor: Colors.white, 
        elevation: 0,
        automaticallyImplyLeading: false, 
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('demandes')
            .where('artisan_id', isEqualTo: user?.uid)
            .where('status', isEqualTo: 'accepted') 
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("Aucun chantier en cours", style: GoogleFonts.inter(color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              String id = snapshot.data!.docs[index].id;
              
              String adresse = data['address'] ?? 'Non renseignée';
              String phone = data['phone'] ?? '';
              Timestamp? dateCreation = data['createdAt'] as Timestamp?;
              String clientEmail = data['client_email'] ?? 'Client Fixeo';

              // ✅ RENDRE LA CARTE CLIQUABLE
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DemandeDetailArtisan(demandeId: id, data: data),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                    border: Border.all(color: primaryColor.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                                child: Text("EN COURS", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
                              ),
                              const SizedBox(width: 12),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.blue, size: 22),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatPage(
                                        demandeId: id,
                                        titreChantier: data['title'] ?? 'Chat',
                                        emailDestinataire: clientEmail,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          Text(_calculerDuree(dateCreation), style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(data['title'] ?? 'Sans titre', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(adresse, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B))),
                      const Divider(height: 30),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: phone.isNotEmpty ? () => appelerClient(context, phone, id) : null,
                              icon: const Icon(Icons.phone, size: 18),
                              label: const Text("APPELER"),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, elevation: 0),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => afficherDialogFinChantier(context, id),
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.grey), foregroundColor: Colors.black),
                              child: const Text("TERMINER"),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}