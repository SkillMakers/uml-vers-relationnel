-- Héritage, stratégie 1 : une seule table pour toute la hiérarchie (Paiement, PaiementCarte, PaiementVirement).
-- À lancer avec psql -f : les erreurs sont voulues.
DROP SCHEMA IF EXISTS h1 CASCADE;
CREATE SCHEMA h1;
SET search_path TO h1;

CREATE TABLE commande (numero VARCHAR(20) PRIMARY KEY);
CREATE TABLE paiement (
    id_paiement   INTEGER PRIMARY KEY,
    montant       NUMERIC(10, 2) NOT NULL,
    date_paie     DATE NOT NULL,
    type          VARCHAR(8) NOT NULL CHECK (type IN ('CARTE', 'VIREMENT')),
    numero_carte  VARCHAR(19),          -- seulement pour les cartes : forcément NULL autorisé
    iban          VARCHAR(34),          -- seulement pour les virements : forcément NULL autorisé
    numero        VARCHAR(20) NOT NULL UNIQUE REFERENCES commande (numero)
);
INSERT INTO commande VALUES ('C-001'), ('C-002');

-- GIVEN une seule table, sans autre contrainte
-- WHEN on enregistre un paiement par carte sans numéro de carte, et avec un IBAN
INSERT INTO paiement VALUES (1, 21.90, '2026-12-01', 'CARTE', NULL, 'FR76 3000 6000 0112 3456 7890 189', 'C-001');
-- THEN il est accepté
SELECT id_paiement, type, numero_carte, iban FROM paiement;
-- WHEN un deuxième paiement pour la même commande
INSERT INTO paiement VALUES (2, 21.90, '2026-12-02', 'VIREMENT', NULL, 'FR76 1111', 'C-001');
-- THEN il est refusé : la règle 0..1 tient

-- Correction : une contrainte CHECK par type.
DELETE FROM paiement;
ALTER TABLE paiement ADD CONSTRAINT champs_selon_type CHECK (
    (type = 'CARTE'    AND numero_carte IS NOT NULL AND iban IS NULL) OR
    (type = 'VIREMENT' AND iban IS NOT NULL AND numero_carte IS NULL));
-- GIVEN la contrainte champs_selon_type
-- WHEN on refait le paiement par carte sans numéro de carte, et avec un IBAN
INSERT INTO paiement VALUES (1, 21.90, '2026-12-01', 'CARTE', NULL, 'FR76 3000 6000 0112 3456 7890 189', 'C-001');
-- THEN il est refusé
-- WHEN on enregistre un paiement par carte correct
INSERT INTO paiement VALUES (1, 21.90, '2026-12-01', 'CARTE', '4970 **** **** 1234', NULL, 'C-001');
-- THEN il est accepté
SELECT id_paiement, type, numero_carte, iban FROM paiement;
