-- Héritage, stratégie 2 : une table par classe fille concrète, pas de table pour la classe abstraite.
-- À lancer avec psql -f.
DROP SCHEMA IF EXISTS h2 CASCADE;
CREATE SCHEMA h2;
SET search_path TO h2;

CREATE TABLE commande (numero VARCHAR(20) PRIMARY KEY);
CREATE TABLE paiement_carte (
    id_paiement   INTEGER PRIMARY KEY,
    montant       NUMERIC(10, 2) NOT NULL,
    date_paie     DATE NOT NULL,
    numero_carte  VARCHAR(19) NOT NULL,
    numero        VARCHAR(20) NOT NULL UNIQUE REFERENCES commande (numero)
);
CREATE TABLE paiement_virement (
    id_paiement  INTEGER PRIMARY KEY,
    montant      NUMERIC(10, 2) NOT NULL,
    date_paie    DATE NOT NULL,
    iban         VARCHAR(34) NOT NULL,
    numero       VARCHAR(20) NOT NULL UNIQUE REFERENCES commande (numero)
);
INSERT INTO commande VALUES ('C-001');

-- GIVEN deux tables filles, chacune avec son UNIQUE sur la commande
-- WHEN la commande C-001 est payée par carte, puis par virement
INSERT INTO paiement_carte VALUES (1, 21.90, '2026-12-01', '4970 **** **** 1234', 'C-001');
INSERT INTO paiement_virement VALUES (1, 21.90, '2026-12-02', 'FR76 3000 6000 0112 3456 7890 189', 'C-001');
-- THEN les deux sont acceptés : la commande est payée deux fois, et le paiement 1 existe deux fois
SELECT 'carte' AS table_fille, id_paiement, montant, numero FROM paiement_carte
UNION ALL
SELECT 'virement', id_paiement, montant, numero FROM paiement_virement;
