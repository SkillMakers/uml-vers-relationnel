-- Le piège : « une commande contient au moins un produit » (1..*) n'est garanti par aucune clé.
-- À lancer avec psql -f, APRÈS ex1-boutique.sql (même base) : les erreurs sont voulues.
SET search_path TO ex1;
DELETE FROM commande WHERE numero = 'C-002';   -- la commande vide créée par le test 6

-- Contrôle différé à la validation de la transaction : la commande et ses lignes s'insèrent ensemble.
CREATE OR REPLACE FUNCTION commande_sans_ligne() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    num VARCHAR(20) := CASE WHEN TG_TABLE_NAME = 'commande' THEN NEW.numero ELSE OLD.numero END;
BEGIN
    -- Verrouiller la commande : sans ce verrou, deux sessions qui retirent chacune une ligne différente
    -- verraient encore la ligne de l'autre au moment du contrôle, et videraient la commande ensemble.
    PERFORM 1 FROM commande WHERE numero = num FOR UPDATE;
    IF FOUND AND NOT EXISTS (SELECT 1 FROM ligne_commande WHERE numero = num) THEN
        RAISE EXCEPTION 'la commande % n''a aucune ligne', num;
    END IF;
    RETURN NULL;
END $$;
-- À la création de la commande…
DROP TRIGGER IF EXISTS au_moins_une_ligne ON commande;
CREATE CONSTRAINT TRIGGER au_moins_une_ligne
    AFTER INSERT ON commande DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION commande_sans_ligne();
-- …et quand on retire sa dernière ligne.
DROP TRIGGER IF EXISTS derniere_ligne ON ligne_commande;
CREATE CONSTRAINT TRIGGER derniere_ligne
    AFTER DELETE OR UPDATE OF numero ON ligne_commande DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION commande_sans_ligne();

-- Test 1
-- GIVEN les deux déclencheurs
-- WHEN on crée une commande sans ligne
BEGIN;
INSERT INTO commande VALUES ('C-003', '2026-12-04', 'EN_ATTENTE', 1, 10);
COMMIT;
-- THEN refusée à la validation

-- Test 2
-- WHEN on crée la commande et sa ligne dans la même transaction
BEGIN;
INSERT INTO commande VALUES ('C-004', '2026-12-04', 'EN_ATTENTE', 1, 10);
INSERT INTO ligne_commande VALUES ('C-004', 'PAP-07', 3, 4.90);
COMMIT;
-- THEN acceptée

-- Test 3
-- GIVEN C-004 n'a qu'une ligne
-- WHEN on retire cette ligne
DELETE FROM ligne_commande WHERE numero = 'C-004';
-- THEN refusé

-- Test 4
-- WHEN on supprime la commande ET ses lignes ensemble
BEGIN;
DELETE FROM ligne_commande WHERE numero = 'C-004';
DELETE FROM commande WHERE numero = 'C-004';
COMMIT;
-- THEN accepté
SELECT numero, statut FROM commande ORDER BY numero;
