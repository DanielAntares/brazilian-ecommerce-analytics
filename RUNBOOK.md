# Runbook — day-to-day operation

The dashboard reads from a PostgreSQL database running in Docker. That database
must be running before you open / refresh the Power BI file.

## Connection details (Power BI → Get Data → PostgreSQL)
- **Server:** `localhost:5544`
- **Database:** `olist`
- **User / Password:** `olist` / `olist`

## Start it (before opening Power BI)
1. Make sure **Docker Desktop is running** — look for the **whale icon** in the
   system tray (bottom-right, by the clock). It should be steady, not animating.
   - If it's not there: open **Docker Desktop** from the Start menu, wait ~1 min.
   - The `olist_pg` container is set to **auto-start** with Docker, so usually
     there's nothing else to do.
2. Open the Power BI file → **Home → Refresh**.

## Check whether it's actually running (any one of these)
- **Docker Desktop GUI:** open it → **Containers** → `olist_pg` shows a green
  **Running** status.
- **PowerShell** (from this folder, `D:\DS_Project\Proj2`):
  ```powershell
  docker compose ps
  ```
  STATUS should read **`Up ... 0.0.0.0:5544->5432/tcp`**. Empty or `Exited` = not running.
- **Definitive data test** (proves the data is there, not just the container):
  ```powershell
  docker compose exec db psql -U olist -d olist -c "select count(*) from model.fact_orders;"
  ```
  Should return **99441**.

## If it's NOT running (or Power BI says "target machine actively refused it")
```powershell
cd D:\DS_Project\Proj2
docker compose up -d
```
Then re-check with `docker compose ps`, and refresh Power BI.

## Stopping (optional)
```powershell
docker compose stop     # stop the DB, keep the data
docker compose down     # remove the container, KEEP the data (it's in a volume)
```
⚠️ **Never run `docker compose down -v`** — the `-v` deletes the data volume, and
you'd have to reload from the CSVs (sql/00_setup). Plain `down`/`stop` are safe.

## If the data is ever actually gone (volume lost)
Reload it from scratch (CSVs must be in `data/raw/` — see its README):
```powershell
docker compose up -d
Get-Content sql/00_setup/01_create_raw_schema.sql | docker compose exec -T db psql -U olist -d olist
Get-Content sql/00_setup/02_load_raw_docker.sql   | docker compose exec -T db psql -U olist -d olist
Get-Content sql/02_model/01_build_model.sql       | docker compose exec -T db psql -U olist -d olist
Get-Content sql/03_analysis/09_create_report_views.sql | docker compose exec -T db psql -U olist -d olist
```
```
