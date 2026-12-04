-- Exercice 2 : le club de sport.
-- À lancer avec psql -f : les erreurs sont voulues.
DROP SCHEMA IF EXISTS ex2 CASCADE;
CREATE SCHEMA ex2;
SET search_path TO ex2;

-- Héritage avec chevauchement (une personne peut être adhérent ET coach) : une table par classe.
CREATE TABLE personne (
    id_personne  INTEGER PRIMARY KEY,
    nom          VARCHAR(100) NOT NULL,
    email        VARCHAR(200) NOT NULL UNIQUE
);
-- Association réflexive Adhérent 0..1 parrain — * parrainés : une clé étrangère vers sa propre table.
CREATE TABLE adherent (
    id_personne    INTEGER PRIMARY KEY REFERENCES personne (id_personne),
    date_adhesion  DATE NOT NULL,
    id_parrain     INTEGER REFERENCES adherent (id_personne),
    CHECK (id_parrain <> id_personne)
);
CREATE TABLE coach (
    id_personne  INTEGER PRIMARY KEY REFERENCES personne (id_personne),
    diplome      VARCHAR(100) NOT NULL
);
CREATE TABLE activite (
    id_activite  INTEGER PRIMARY KEY,
    nom          VARCHAR(100) NOT NULL
);
-- Composition Activité 1 ◆— 1..* Créneau : la clé du créneau contient celle de l'activité, et la suppression part en cascade.
-- Comme dans ex1, le « 1 » de 1..* (au moins un créneau) n'est garanti par aucune clé (test 5).
CREATE TABLE creneau (
    id_activite  INTEGER REFERENCES activite (id_activite) ON DELETE CASCADE,
    num_creneau  INTEGER,
    jour         VARCHAR(10) NOT NULL,
    heure        TIME NOT NULL,
    id_coach     INTEGER NOT NULL REFERENCES coach (id_personne),
    PRIMARY KEY (id_activite, num_creneau)
);
-- Adhérent * — * Créneau avec la classe d'association Inscription (date).
CREATE TABLE inscription (
    id_adherent       INTEGER REFERENCES adherent (id_personne),
    id_activite       INTEGER,
    num_creneau       INTEGER,
    date_inscription  DATE NOT NULL,
    PRIMARY KEY (id_adherent, id_activite, num_creneau),
    FOREIGN KEY (id_activite, num_creneau) REFERENCES creneau (id_activite, num_creneau) ON DELETE CASCADE
);

INSERT INTO personne VALUES (1, 'Léa', 'lea@club.fr'), (2, 'Hugo', 'hugo@club.fr'), (3, 'Inès', 'ines@club.fr');
INSERT INTO adherent VALUES (1, '2025-09-01', NULL), (2, '2026-01-10', 1);
INSERT INTO coach VALUES (1, 'BPJEPS'), (3, 'STAPS');
INSERT INTO activite VALUES (1, 'Escalade'), (2, 'Yoga');
INSERT INTO creneau VALUES (1, 1, 'lundi', '18:00', 3), (1, 2, 'jeudi', '19:00', 1), (2, 1, 'mardi', '12:30', 3);
INSERT INTO inscription VALUES (2, 1, 1, '2026-01-12'), (2, 2, 1, '2026-01-12'), (1, 2, 1, '2025-09-03');

-- Test 1
-- GIVEN Léa est adhérente et coach
-- WHEN on liste les personnes avec leurs deux rôles
SELECT p.nom, p.email, a.date_adhesion, c.diplome
FROM personne p
LEFT JOIN adherent a ON a.id_personne = p.id_personne
LEFT JOIN coach c ON c.id_personne = p.id_personne
ORDER BY p.id_personne;
-- THEN Léa a un seul nom et un seul e-mail, et les deux rôles

-- Test 2
-- GIVEN Hugo est adhérent
-- WHEN il se parraine lui-même
UPDATE adherent SET id_parrain = 2 WHERE id_personne = 2;
-- THEN refusé par la vérification

-- Test 3
-- GIVEN Hugo n'est pas coach
-- WHEN on lui fait animer un créneau
INSERT INTO creneau VALUES (2, 2, 'vendredi', '18:00', 2);
-- THEN refusé par la clé étrangère vers coach

-- Test 4
-- GIVEN l'escalade a deux créneaux, dont un avec une inscription
SELECT (SELECT count(*) FROM creneau) AS creneaux, (SELECT count(*) FROM inscription) AS inscriptions;
-- WHEN on supprime l'escalade
DELETE FROM activite WHERE id_activite = 1;
-- THEN ses créneaux et leurs inscriptions partent avec elle
SELECT (SELECT count(*) FROM creneau) AS creneaux, (SELECT count(*) FROM inscription) AS inscriptions;

-- Test 5
-- GIVEN le diagramme dit « une activité a au moins un créneau » (1..*)
-- WHEN on crée une activité sans créneau
INSERT INTO activite VALUES (3, 'Boxe');
-- THEN acceptée : même piège que la commande sans ligne
