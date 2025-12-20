import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class ArtisanDetailView extends StatelessWidget {
  final String artisanId;
  const ArtisanDetailView({super.key, required this.artisanId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Profil de l'Artisan"),
        leading: const BackButton(color: Colors.black),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(artisanId).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final double avg = (data['avgRating'] ?? 0.0).toDouble();
          final int count = data['ratingCount'] ?? 0;
          final int jobs = data['jobsCompleted'] ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Profil
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 45, backgroundColor: Colors.orange.shade100,
                        child: Text(data['displayName']?[0] ?? "A", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.orange)),
                      ),
                      const SizedBox(height: 15),
                      Text(data['displayName'] ?? "Entreprise Pro", style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 24),
                          Text(" $avg", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(" ($count avis)", style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Stats rapides
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat("Missions", "$jobs"),
                      const VerticalDivider(),
                      _buildStat("Ville", data['city'] ?? "N/A"),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                const Text("Présentation", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(data['bio'] ?? "Cet artisan n'a pas encore rédigé sa présentation.", style: const TextStyle(color: Colors.black87, height: 1.5)),
                const SizedBox(height: 30),

                const Text("Spécialités", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: (data['categories'] as List? ?? []).map((c) => Chip(label: Text(c))).toList(),
                ),
                
                const SizedBox(height: 30),
                const Text("Derniers avis", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                
                // On affiche les avis réels tirés des demandes terminées
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('demandes')
                      .where('artisan_id', isEqualTo: artisanId)
                      .where('isRated', isEqualTo: true)
                      .limit(5)
                      .snapshots(),
                  builder: (context, revSnap) {
                    if (!revSnap.hasData) return const SizedBox();
                    if (revSnap.data!.docs.isEmpty) return const Text("Aucun avis pour le moment.", style: TextStyle(color: Colors.grey));
                    
                    return Column(
                      children: revSnap.data!.docs.map((doc) {
                        final rev = doc.data() as Map<String, dynamic>;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text("${rev['rating']} / 5 ⭐", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: Text(rev['review'] ?? "Pas de commentaire.", style: const TextStyle(fontSize: 12)),
                          ),
                        );
                      }).toList(),
                    );
                  }
                )
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildStat(String label, String val) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}