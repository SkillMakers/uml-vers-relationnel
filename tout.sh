#!/usr/bin/env bash
# Exécute chaque script dans un PostgreSQL 16 jetable et écrit les sorties dans preuves/.
# Usage : bash tout.sh   (Docker doit tourner)
set -eu
cd "$(dirname "$0")"
C=pg-uml-vers-relationnel
docker run -d --rm --name "$C" -e POSTGRES_PASSWORD=demo postgres:16 >/dev/null
trap 'docker stop "$C" >/dev/null' EXIT
# Par TCP : le serveur temporaire de l'initialisation n'écoute que sur le socket local.
until docker exec "$C" pg_isready -h 127.0.0.1 -U postgres -q; do sleep 1; done
mkdir -p preuves
docker exec "$C" psql -h 127.0.0.1 -U postgres -tAc "SELECT version()" > preuves/version.txt
for f in ex1-boutique ex1-piege heritage-1-table-unique heritage-2-tables-filles heritage-3-table-par-classe ex2-club; do
  # Les deux flux sont fusionnés DANS le conteneur, sinon les erreurs se rangent sous la mauvaise commande.
  docker exec -i "$C" sh -c 'psql -h 127.0.0.1 -U postgres -a -v VERBOSITY=default 2>&1' < "$f.sql" > "preuves/$f.txt"
done
echo "sorties dans preuves/"
