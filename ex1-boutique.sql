-- Exercice 1 : la boutique (diagramme de classe de la vidéo UML classe) traduite en tables.
-- À lancer avec psql -f : les erreurs sont voulues (pas en une seule transaction, pas avec ON_ERROR_STOP).
DROP SCHEMA IF EXISTS ex1 CASCADE;
CREATE SCHEMA ex1;
SET search_path TO ex1;

-- Règle 1 : une classe devient une table, un attribut une colonne, et on ajoute une clé.
CREATE TABLE client (
    id_client  INTEGER PRIMARY KEY,
    nom        VARCHAR(100) NOT NULL,
    email      VARCHAR(200) NOT NULL UNIQUE
);
-- Composition Client 1 ◆— 1..* Adresse : clé étrangère obligatoire, suppression en cascade.
-- Le « 1 » de 1..* (au moins une adresse) n'est garanti par aucune clé : voir ex1-piege.sql.
CREATE TABLE adresse (
    id_adresse   INTEGER PRIMARY KEY,
    rue          VARCHAR(200) NOT NULL,
    ville        VARCHAR(100) NOT NULL,
    code_postal  VARCHAR(10) NOT NULL,
    id_client    INTEGER NOT NULL REFERENCES client (id_client) ON DELETE CASCADE
);
CREATE TABLE categorie (
    id_categorie  INTEGER PRIMARY KEY,
    nom           VARCHAR(100) NOT NULL
);
-- Produit * — 1 Categorie : la clé étrangère va du côté « plusieurs » (Produit).
CREATE TABLE produit (
    reference     VARCHAR(20) PRIMARY KEY,
    nom           VARCHAR(100) NOT NULL,
    prix          NUMERIC(10, 2) NOT NULL,
    id_categorie  INTEGER NOT NULL REFERENCES categorie (id_categorie)
);
-- L'énumération StatutCommande devient une contrainte CHECK.
CREATE TABLE commande (
    numero      VARCHAR(20) PRIMARY KEY,
    date_cmd    DATE NOT NULL,
    statut      VARCHAR(10) NOT NULL
                CHECK (statut IN ('EN_ATTENTE', 'PAYEE', 'EXPEDIEE', 'LIVREE')),
    id_client   INTEGER NOT NULL REFERENCES client (id_client),
    id_adresse  INTEGER NOT NULL REFERENCES adresse (id_adresse)
    -- Limite : rien n'oblige l'adresse de livraison à appartenir au client de la commande
    -- (il faudrait une clé étrangère composée (id_adresse, id_client)). Gardé simple pour l'exercice.
);
-- Commande * — 1..* Produit avec la classe d'association LigneCommande : une table de jonction,
-- sa clé est la paire des deux clés étrangères, ses colonnes sont les attributs de la classe d'association.
CREATE TABLE ligne_commande (
    numero         VARCHAR(20) REFERENCES commande (numero),
    reference      VARCHAR(20) REFERENCES produit (reference),
    quantite       INTEGER NOT NULL CHECK (quantite > 0),
    prix_unitaire  NUMERIC(10, 2) NOT NULL,
    PRIMARY KEY (numero, reference)
);
-- Commande 1 — 0..1 Paiement : clé étrangère côté Paiement, rendue UNIQUE.
-- Héritage (Paiement abstraite, PaiementCarte, PaiementVirement) : une table par classe,
-- avec un discriminant (type) recopié dans les filles pour qu'un paiement ne soit que d'un seul type
-- (généralisation {disjoint}). Limite : un paiement sans ligne fille reste accepté (test 7).
CREATE TABLE paiement (
    id_paiement  INTEGER PRIMARY KEY,
    montant      NUMERIC(10, 2) NOT NULL,
    date_paie    DATE NOT NULL,
    type         VARCHAR(8) NOT NULL CHECK (type IN ('CARTE', 'VIREMENT')),
    numero       VARCHAR(20) NOT NULL UNIQUE REFERENCES commande (numero),
    UNIQUE (id_paiement, type)
);
CREATE TABLE paiement_carte (
    id_paiement   INTEGER PRIMARY KEY,
    type          VARCHAR(8) NOT NULL DEFAULT 'CARTE' CHECK (type = 'CARTE'),
    numero_carte  VARCHAR(19) NOT NULL,
    FOREIGN KEY (id_paiement, type) REFERENCES paiement (id_paiement, type) ON DELETE CASCADE
);
CREATE TABLE paiement_virement (
    id_paiement  INTEGER PRIMARY KEY,
    type         VARCHAR(8) NOT NULL DEFAULT 'VIREMENT' CHECK (type = 'VIREMENT'),
    iban         VARCHAR(34) NOT NULL,
    FOREIGN KEY (id_paiement, type) REFERENCES paiement (id_paiement, type) ON DELETE CASCADE
);

-- Données
INSERT INTO client VALUES (1, 'Alice', 'alice@exemple.fr'), (2, 'Bruno', 'bruno@exemple.fr');
INSERT INTO adresse VALUES
    (10, '3 rue des Lilas', 'Lyon', '69003', 1),
    (11, '8 avenue Foch', 'Paris', '75016', 1),
    (20, '12 quai Vert', 'Nantes', '44000', 2);
INSERT INTO categorie VALUES (1, 'Livres'), (2, 'Papeterie');
INSERT INTO produit VALUES ('LIV-01', 'Le Petit Prince', 8.50, 1), ('PAP-07', 'Carnet A5', 4.90, 2);
INSERT INTO commande VALUES ('C-001', '2026-12-01', 'PAYEE', 1, 11);
INSERT INTO ligne_commande VALUES ('C-001', 'LIV-01', 2, 8.50), ('C-001', 'PAP-07', 1, 4.90);
INSERT INTO paiement VALUES (1, 21.90, '2026-12-01', 'CARTE', 'C-001');
INSERT INTO paiement_carte (id_paiement, numero_carte) VALUES (1, '4970 **** **** 1234');

-- Test 1
-- GIVEN la commande C-001 contient déjà le produit LIV-01
-- WHEN on ajoute une deuxième fois la même ligne (même commande, même produit)
INSERT INTO ligne_commande VALUES ('C-001', 'LIV-01', 1, 8.50);
-- THEN refusée par la clé de la table de jonction

-- Test 2
-- GIVEN la commande C-001 est déjà payée
-- WHEN on enregistre un deuxième paiement pour elle
INSERT INTO paiement VALUES (2, 21.90, '2026-12-02', 'VIREMENT', 'C-001');
-- THEN refusé (0..1 = UNIQUE)

-- Test 3
-- GIVEN le paiement 1 est un paiement par carte
-- WHEN on l'enregistre aussi comme virement
INSERT INTO paiement_virement (id_paiement, iban) VALUES (1, 'FR76 3000 6000 0112 3456 7890 189');
-- THEN refusé par le discriminant

-- Test 4
-- GIVEN Bruno n'a passé aucune commande et a une adresse
SELECT count(*) AS adresses_avant FROM adresse;
-- WHEN on le supprime
DELETE FROM client WHERE id_client = 2;
-- THEN son adresse part avec lui (composition)
SELECT count(*) AS adresses_apres FROM adresse;

-- Test 5
-- GIVEN Alice a une commande
-- WHEN on la supprime
DELETE FROM client WHERE id_client = 1;
-- THEN refusé : la commande garde son client et son adresse

-- Test 6
-- GIVEN le diagramme dit « une commande contient au moins un produit » (1..*)
-- WHEN on crée une commande sans aucune ligne
INSERT INTO commande VALUES ('C-002', '2026-12-03', 'EN_ATTENTE', 1, 10);
-- THEN acceptée : aucune clé n'impose le « au moins un »
SELECT c.numero, count(l.reference) AS lignes
FROM commande c LEFT JOIN ligne_commande l ON l.numero = c.numero
GROUP BY c.numero ORDER BY c.numero;

-- Test 7
-- GIVEN Paiement est abstraite : tout paiement devrait être une carte ou un virement
-- WHEN on crée un paiement de type VIREMENT sans ligne dans paiement_virement
INSERT INTO paiement VALUES (3, 10.00, '2026-12-05', 'VIREMENT', 'C-002');
-- THEN accepté : un virement sans IBAN, même piège que le test 6
SELECT p.id_paiement, p.type, v.iban
FROM paiement p LEFT JOIN paiement_virement v ON v.id_paiement = p.id_paiement
ORDER BY p.id_paiement;
DELETE FROM paiement WHERE id_paiement = 3;
