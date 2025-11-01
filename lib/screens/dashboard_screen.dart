import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('produits').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Aucune donnée disponible'));
          }

          final produits = snapshot.data!.docs
              .map((doc) =>
                  Produit.fromMap(doc.data() as Map<String, dynamic>, doc.id))
              .toList();

          final totalProduits = produits.length;
          final totalStock =
              produits.fold<int>(0, (sum, p) => sum + p.quantite);
          final valeurStock =
              produits.fold<double>(0, (sum, p) => sum + (p.prix * p.quantite));
          final produitsEnRupture =
              produits.where((p) => p.quantite == 0).length;
          final produitsStockFaible =
              produits.where((p) => p.quantite > 0 && p.quantite < 10).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatCard(
                  'Total produits',
                  totalProduits.toString(),
                  Icons.inventory,
                  Colors.blue,
                ),
                const SizedBox(height: 16),
                _buildStatCard(
                  'Stock total',
                  '$totalStock unités',
                  Icons.format_list_numbered,
                  Colors.green,
                ),
                const SizedBox(height: 16),
                _buildStatCard(
                  'Valeur du stock',
                  '${valeurStock.toStringAsFixed(2)} DH',
                  Icons.attach_money,
                  Colors.orange,
                ),
                const SizedBox(height: 16),
                _buildStatCard(
                  'Produits en rupture',
                  produitsEnRupture.toString(),
                  Icons.warning,
                  Colors.red,
                ),
                const SizedBox(height: 16),
                _buildStatCard(
                  'Stock faible (<10)',
                  produitsStockFaible.toString(),
                  Icons.error_outline,
                  Colors.amber,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Produits en rupture de stock',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...produits
                    .where((p) => p.quantite == 0)
                    .map((p) => Card(
                          color: Colors.red.shade50,
                          child: ListTile(
                            leading: const Icon(Icons.warning, color: Colors.red),
                            title: Text(p.nom),
                            subtitle: Text(p.description),
                            trailing: Text(
                              'Stock: ${p.quantite}',
                              style: const TextStyle(
                                  color: Colors.red, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ))
                    .toList(),
                if (produits.where((p) => p.quantite == 0).isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Aucun produit en rupture',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                const Text(
                  'Stock faible (< 10 unités)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...produits
                    .where((p) => p.quantite > 0 && p.quantite < 10)
                    .map((p) => Card(
                          color: Colors.amber.shade50,
                          child: ListTile(
                            leading: const Icon(Icons.error_outline,
                                color: Colors.amber),
                            title: Text(p.nom),
                            subtitle: Text(p.description),
                            trailing: Text(
                              'Stock: ${p.quantite}',
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ))
                    .toList(),
                if (produits
                    .where((p) => p.quantite > 0 && p.quantite < 10)
                    .isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Aucun produit avec stock faible',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
