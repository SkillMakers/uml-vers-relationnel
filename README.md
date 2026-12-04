# Diagramme de classe UML vers modèle relationnel : exercices corrigés

Code SQL de la vidéo ItSkillsMaker « Diagramme de classe UML vers modèle relationnel : exercices corrigés ».
Vidéo : https://youtu.be/I2Pxuv14Lzk

Chaque règle de passage du diagramme de classe aux tables est exécutée sur PostgreSQL 16, avec ses tests
(`-- GIVEN`, `-- WHEN`, `-- THEN`). Les erreurs dans les sorties sont voulues : ce sont les contraintes qui refusent.

| Fichier | Bloc de la vidéo |
|---|---|
| `ex1-boutique.sql` | Exercice 1 : la boutique (classe, 1 — *, 1 — 0..1, * — *, classe d'association, composition, énumération, héritage) et 7 tests |
| `heritage-1-table-unique.sql` | Héritage, traduction 1 : une seule table pour toute la hiérarchie |
| `heritage-2-tables-filles.sql` | Héritage, traduction 2 : une table par classe fille, et la commande payée deux fois |
| `heritage-3-table-par-classe.sql` | Héritage, traduction 3 : une table par classe, sans discriminant |
| `ex2-club.sql` | Exercice 2 : le club de sport (héritage {overlapping}, association réflexive, composition) et 5 tests |
| `ex1-piege.sql` | Le piège : la multiplicité 1..* imposée par un déclencheur de contrainte différé (à lancer après `ex1-boutique.sql`) |
| `preuves/` | Les sorties exactes montrées dans la vidéo |

```sh
bash tout.sh    # lance un PostgreSQL 16 jetable dans Docker, exécute les scripts, écrit preuves/
```

Sans Docker, chaque script se lance avec `psql -f <fichier>.sql` sur une base de test (sans `ON_ERROR_STOP`).

Les cours d'abord : diagramme de classe UML (https://youtu.be/JYACu6sdkhw) et Merise MCD et MLD
(https://youtu.be/W3tyVQxvOOU).
