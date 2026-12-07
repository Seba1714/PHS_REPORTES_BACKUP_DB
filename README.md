# PHS_REPORTES_BACKUP_DB · Backups de la base de PHS

Copia automática de la base de Supabase de PHS (app de reportes + CRM). Corre todos los días a las 3:17 (hora Argentina) y se puede correr a mano. Cada backup se guarda **60 días** en GitHub (no queda en el código del repo, sino como archivo descargable de cada ejecución).

## Qué guarda cada backup
| Archivo | Para qué |
|---|---|
| `base_completa.dump` | Todas las tablas de la app: empresas, establecimientos, actividades, reportes, no conformidades, plantillas, perfiles, CRM… Es lo que se usa para restaurar. |
| `usuarios.dump` | Usuarios y contraseñas de Supabase (Authentication). |
| `empresas.csv` / `establecimientos.csv` | Para abrir en Excel y ver que los datos están. |
| `resumen.txt` | Cuántas empresas, establecimientos, reportes, etc. había ese día. |

**No incluye** los archivos subidos a Storage (fotos/adjuntos de no conformidades): esos se sincronizan a Google Drive desde la app.

Si un backup falla (o no encuentra las tablas de empresas y establecimientos), GitHub manda un mail de aviso.

## Puesta en marcha (una sola vez)
1. **Conexión a la base**: en Supabase → botón **Connect** → **Session pooler** → copiar la URI y reemplazar `[YOUR-PASSWORD]` por la contraseña de la base. Tiene que ser la de *Session pooler* (la conexión directa no funciona desde GitHub).
2. **Guardarla como secreto**: en este repo → **Settings → Secrets and variables → Actions → New repository secret**.
   - Name: `SUPABASE_DB_URL`
   - Secret: la URI completa del paso 1
3. **Probar**: pestaña **Actions → Backup base PHS → Run workflow**. A los 2-3 minutos tiene que aparecer en verde, con el resumen y el archivo para descargar abajo de todo (*Artifacts*).

## Descargar un backup
**Actions** → elegir una ejecución en verde → abajo, en *Artifacts*, `backup_phs_AAAA-MM-DD` → se descarga un .zip.

## Restaurar (solo si se perdieron datos)
No restaurar encima de la base en uso sin revisarlo antes: lo más seguro es restaurar en un proyecto de Supabase nuevo y desde ahí recuperar lo que falte.
```bash
pg_restore --no-owner --no-privileges -d "URI-DEL-PROYECTO-DESTINO" base_completa.dump
```
(El aviso `schema "public" already exists` es normal.)
