#!/usr/bin/env bash
# Backup de la base de PHS (Supabase).
# Uso: SUPABASE_DB_URL="postgresql://..." scripts/backup.sh <carpeta_salida>
#
# Genera:
#   base_completa.dump      toda la información de la app (esquema public: empresas, establecimientos,
#                           reportes, no conformidades, CRM...). Se restaura con pg_restore.
#   usuarios.dump           usuarios y contraseñas (esquema auth). Si falla, el backup sigue igual.
#   empresas.csv            para abrir en Excel y ver que los datos están
#   establecimientos.csv    idem (con el nombre de la empresa)
#   resumen.txt             cantidad de filas por tabla
set -euo pipefail

: "${SUPABASE_DB_URL:?Falta el secreto SUPABASE_DB_URL}"
SALIDA="${1:?Indicá la carpeta de salida}"
mkdir -p "$SALIDA"
export PGCONNECT_TIMEOUT=30

echo "1/4 Backup completo de la app (esquema public)"
pg_dump "$SUPABASE_DB_URL" --format=custom --no-owner --no-privileges --schema=public \
  --file="$SALIDA/base_completa.dump"
# Comprobar que el archivo se puede leer y trae las tablas clave
pg_restore --list "$SALIDA/base_completa.dump" > "$SALIDA/.contenido.txt"
for t in empresas establecimientos; do
  if ! grep -qE "TABLE DATA public $t " "$SALIDA/.contenido.txt"; then
    echo "ERROR: el backup no contiene los datos de la tabla $t" >&2
    exit 1
  fi
done
rm "$SALIDA/.contenido.txt"

echo "2/4 Usuarios (esquema auth)"
if ! pg_dump "$SUPABASE_DB_URL" --format=custom --no-owner --no-privileges --schema=auth --data-only \
     --file="$SALIDA/usuarios.dump" 2> "$SALIDA/.error_usuarios.txt"; then
  echo "AVISO: no se pudo copiar el esquema de usuarios (el backup de datos está completo igual):"
  cat "$SALIDA/.error_usuarios.txt"
  rm -f "$SALIDA/usuarios.dump"
fi
rm -f "$SALIDA/.error_usuarios.txt"

echo "3/4 Empresas y establecimientos en CSV"
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -q -c \
  "\copy (select * from public.empresas order by nombre) to '$SALIDA/empresas.csv' with (format csv, header true)"
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -q -c \
  "\copy (select e.nombre as empresa, s.* from public.establecimientos s join public.empresas e on e.id = s.empresa_id order by e.nombre, s.nombre) to '$SALIDA/establecimientos.csv' with (format csv, header true)"

echo "4/4 Resumen"
{
  echo "Backup PHS · $(TZ=America/Argentina/Buenos_Aires date '+%d/%m/%Y %H:%M') (hora Argentina)"
  echo
  psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -At -F ' | ' -c "
    select 'Empresas', count(*) from public.empresas
    union all select 'Establecimientos', count(*) from public.establecimientos
    union all select 'Reportes', count(*) from public.reportes
    union all select 'Reportes enviados', count(*) from public.reportes_enviados
    union all select 'No conformidades', count(*) from public.no_conformidades
    union all select 'Perfiles (usuarios)', count(*) from public.perfiles"
  echo
  echo "Archivos:"
  ls -lh "$SALIDA" | awk 'NR>1 && $9 != "resumen.txt" {print "  " $9 "  " $5}'
} > "$SALIDA/resumen.txt"
cat "$SALIDA/resumen.txt"
