import 'package:cloud_firestore/cloud_firestore.dart';

class Produit {
  String? id;
  String nom;
  String description;
  int quantite;
  double prix;

  Produit({
    this.id,
    required this.nom,
    required this.description,
    required this.quantite,
    required this.prix,
  });

  factory Produit.fromMap(Map<String, dynamic> map, String id) => Produit(
    id: id,
    nom: map['nom'],
    description: map['description'],
    quantite: map['quantite'],
    prix: (map['prix'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'nom': nom,
    'description': description,
    'quantite': quantite,
    'prix': prix,
  };
}


class MouvementStock {
  String? id;
  String produitId;
  DateTime date;
  int quantite;
  String type; // 'entree' ou 'sortie'

  MouvementStock({
    this.id,
    required this.produitId,
    required this.date,
    required this.quantite,
    required this.type,
  });

  factory MouvementStock.fromMap(Map<String, dynamic> map, String id) => MouvementStock(
    id: id,
    produitId: map['produitId'],
    date: (map['date'] as Timestamp).toDate(),
    quantite: map['quantite'],
    type: map['type'],
  );

  Map<String, dynamic> toMap() => {
    'produitId': produitId,
    'date': date,
    'quantite': quantite,
    'type': type,
  };
}

