-- Héritage, stratégie 3 : une table par classe, la mère et chaque fille, reliées par la clé.
-- À lancer avec psql -f : les erreurs sont voulues.
DROP SCHEMA IF EXISTS h3 CASCADE;
CREATE SCHEMA h3;
SET search_path TO h3;

CREATE TABLE commande (numero VARCHAR(20) PRIMARY KEY);
CREATE TABLE paiement (
    id_paiement  INTEGER PRIMARY KEY,
    montant      NUMERIC(10, 2) NOT NULL,
    date_paie    DATE NOT NULL,
    numero       VARCHAR(20) NOT NULL UNIQUE REFERENCES commande (numero)
);
CREATE TABLE paiement_carte (
    id_paiement   INTEGER PRIMARY KEY REFERENCES paiement (id_paiement),
    numero_carte  VARCHAR(19) NOT NULL
);
CREATE TABLE paiement_virement (
    id_paiement  INTEGER PRIMARY KEY REFERENCES paiement (id_paiement),
    iban         VARCHAR(34) NOT NULL
);
INSERT INTO commande VALUES ('C-001'), ('C-002');

-- GIVEN une table mère et deux tables filles
-- WHEN un deuxième paiement pour C-001
INSERT INTO paiement VALUES (1, 21.90, '2026-12-01', 'C-001');
INSERT INTO paiement VALUES (2, 21.90, '2026-12-02', 'C-001');
-- THEN refusé : la règle 0..1 tient
-- WHEN le paiement 1 est enregistré par carte ET par virement
INSERT INTO paiement_carte VALUES (1, '4970 **** **** 1234');
INSERT INTO paiement_virement VALUES (1, 'FR76 3000 6000 0112 3456 7890 189');
-- THEN les deux sont acceptés : un paiement à la fois carte et virement
SELECT p.id_paiement, c.numero_carte, v.iban
FROM paiement p
LEFT JOIN paiement_carte c ON c.id_paiement = p.id_paiement
LEFT JOIN paiement_virement v ON v.id_paiement = p.id_paiement;

-- Correction : un discriminant dans la mère, recopié et vérifié dans chaque fille.
DROP TABLE paiement_carte, paiement_virement;
-- Le DEFAULT sert seulement à remplir la ligne existante (le paiement 1 est une carte), puis on le retire.
ALTER TABLE paiement ADD COLUMN type VARCHAR(8) NOT NULL DEFAULT 'CARTE' CHECK (type IN ('CARTE', 'VIREMENT'));
ALTER TABLE paiement ALTER COLUMN type DROP DEFAULT;
ALTER TABLE paiement ADD UNIQUE (id_paiement, type);
CREATE TABLE paiement_carte (
    id_paiement   INTEGER PRIMARY KEY,
    type          VARCHAR(8) NOT NULL DEFAULT 'CARTE' CHECK (type = 'CARTE'),
    numero_carte  VARCHAR(19) NOT NULL,
    FOREIGN KEY (id_paiement, type) REFERENCES paiement (id_paiement, type)
);
CREATE TABLE paiement_virement (
    id_paiement  INTEGER PRIMARY KEY,
    type         VARCHAR(8) NOT NULL DEFAULT 'VIREMENT' CHECK (type = 'VIREMENT'),
    iban         VARCHAR(34) NOT NULL,
    FOREIGN KEY (id_paiement, type) REFERENCES paiement (id_paiement, type)
);
-- GIVEN le discriminant : le paiement 1 est de type CARTE
-- WHEN on l'enregistre comme carte, puis comme virement
INSERT INTO paiement_carte (id_paiement, numero_carte) VALUES (1, '4970 **** **** 1234');
INSERT INTO paiement_virement (id_paiement, iban) VALUES (1, 'FR76 3000 6000 0112 3456 7890 189');
-- THEN la carte est acceptée, le virement refusé

-- Limite restante : un paiement sans aucune ligne fille.
-- GIVEN Paiement est abstraite
-- WHEN on crée un paiement de type VIREMENT pour C-002, sans ligne dans paiement_virement
INSERT INTO paiement (id_paiement, montant, date_paie, numero, type) VALUES (2, 15.00, '2026-12-05', 'C-002', 'VIREMENT');
-- THEN accepté : aucune clé n'oblige la mère à avoir une fille (même piège que « au moins un »)
SELECT p.id_paiement, p.type, c.numero_carte, v.iban
FROM paiement p
LEFT JOIN paiement_carte c ON c.id_paiement = p.id_paiement
LEFT JOIN paiement_virement v ON v.id_paiement = p.id_paiement
ORDER BY p.id_paiement;
