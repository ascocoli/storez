import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class MouvementsScreen extends StatefulWidget {
  final Produit? produit;

  const MouvementsScreen({super.key, this.produit});

  @override
  State<MouvementsScreen> createState() => _MouvementsScreenState();
}

class _MouvementsScreenState extends State<MouvementsScreen> {
  String? _selectedProduitId;
  final _quantiteController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedProduitId = widget.produit?.id;
  }

  @override
  void dispose() {
    _quantiteController.dispose();
    super.dispose();
  }

  Future<void> _ajouterMouvement(String type) async {
    if (_selectedProduitId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un produit')),
      );
      return;
    }

    final quantite = int.tryParse(_quantiteController.text);
    if (quantite == null || quantite <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quantité invalide')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final produitDoc = await FirebaseFirestore.instance
          .collection('produits')
          .doc(_selectedProduitId)
          .get();

      if (!produitDoc.exists) {
        throw Exception('Produit introuvable');
      }

      final produit = Produit.fromMap(
        produitDoc.data() as Map<String, dynamic>,
        produitDoc.id,
      );

      int nouvelleQuantite = produit.quantite;
      if (type == 'entree') {
        nouvelleQuantite += quantite;
      } else {
        if (produit.quantite < quantite) {
          throw Exception('Stock insuffisant');
        }
        nouvelleQuantite -= quantite;
      }

      await FirebaseFirestore.instance
          .collection('produits')
          .doc(_selectedProduitId)
          .update({'quantite': nouvelleQuantite});

      final mouvement = MouvementStock(
        produitId: _selectedProduitId!,
        date: DateTime.now(),
        quantite: quantite,
        type: type,
      );

      await FirebaseFirestore.instance
          .collection('mouvements')
          .add(mouvement.toMap());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              type == 'entree' ? 'Entrée enregistrée' : 'Sortie enregistrée',
            ),
          ),
        );
        _quantiteController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mouvements de stock')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Enregistrer un mouvement',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('produits')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const CircularProgressIndicator();
                    }

                    final produits = snapshot.data!.docs
                        .map((doc) => Produit.fromMap(
                            doc.data() as Map<String, dynamic>, doc.id))
                        .toList();

                    return DropdownButtonFormField<String>(
                      value: _selectedProduitId,
                      decoration: const InputDecoration(
                        labelText: 'Produit',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: produits
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.nom} (Stock: ${p.quantite})'),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedProduitId = value);
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _quantiteController,
                  decoration: const InputDecoration(
                    labelText: 'Quantité',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isLoading
                            ? null
                            : () => _ajouterMouvement('entree'),
                        icon: const Icon(Icons.add_circle),
                        label: const Text('Entrée'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isLoading
                            ? null
                            : () => _ajouterMouvement('sortie'),
                        icon: const Icon(Icons.remove_circle),
                        label: const Text('Sortie'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('mouvements')
                  .orderBy('date', descending: true)
                  .limit(50)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Aucun mouvement'));
                }

                final mouvements = snapshot.data!.docs
                    .map((doc) => MouvementStock.fromMap(
                        doc.data() as Map<String, dynamic>, doc.id))
                    .toList();

                return ListView.builder(
                  itemCount: mouvements.length,
                  itemBuilder: (context, index) {
                    final mouvement = mouvements[index];
                    final isEntree = mouvement.type == 'entree';

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('produits')
                          .doc(mouvement.produitId)
                          .get(),
                      builder: (context, produitSnapshot) {
                        String nomProduit = 'Produit inconnu';
                        if (produitSnapshot.hasData &&
                            produitSnapshot.data!.exists) {
                          final data = produitSnapshot.data!.data()
                              as Map<String, dynamic>;
                          nomProduit = data['nom'];
                        }

                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  isEntree ? Colors.green : Colors.red,
                              child: Icon(
                                isEntree ? Icons.arrow_downward : Icons.arrow_upward,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(nomProduit),
                            subtitle: Text(
                              '${isEntree ? "Entrée" : "Sortie"} de ${mouvement.quantite} unités\n${_formatDate(mouvement.date)}',
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
