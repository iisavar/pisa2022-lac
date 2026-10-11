# pisa2022-lac — código de replicación del paper PISA (Education Sciences, MDPI)

Movido el 2026-10-10 desde
`C:\Users\USER\Downloads\Education_Sciences_MDPI\Education_Sciences_MDPI\replication_code\pisa2022_lac`
(decisión de Ignacio: `C:\dev` solo para código; los documentos van a `Documents`).

- Artículo: *Do Home Digital Resources Bridge or Widen the Achievement Gap? Evidence from PISA 2022 in Latin America and the Caribbean*, education-4541332, aceptado (certificado 2026-10-06, pruebas de imprenta 2026-10-09).
- Código publicado en Zenodo v1.0.0 (DOI en `README.md` y `CITATION.cff`). Esta carpeta es la versión vigente: después de la v1.0.0 se tocaron `R/main/08_interaction_plots_standalone.R` y `R/supplementary/S99_run_supp.R` (2026-10-09, figuras 2 y 3 y suplementario de las pruebas de imprenta).
- Cómo correrlo: ver `README.md` (en inglés). Se corre desde esta carpeta (rutas relativas).

## Datos (solo locales, fuera de git)
- `data/raw/CY08MSP_STU_QQQ.SAV` (2.1 GB, SHA256 `9E4EDDAC…916A8C`): microdato público de la OCDE. Es la única copia que queda; las otras dos, idénticas por SHA256, se mandaron a la Papelera el 2026-10-10.
- `data/processed/*.rds`: imputación (`mice_imp_m10.rds`) y base núcleo; se regeneran con el código.
- El `.gitignore` excluye `.SAV`, `.rds`, `.zip`, la cache y `.claude/settings.local.json`.

## Dónde está lo demás
- Manuscrito, pruebas de imprenta, certificado y entregables: `C:\Users\USER\Documents\02_Investigacion\PISA_Education_Sciences\`.
- Copias viejas del código (`_copia_20260924`, `old_langn_run`, `staging_style`, `verificacion_zip`): `C:\dev\_ARCHIVO\pisa2022-lac\`.
- Ficha: `C:\segundo-cerebro\proyectos\Paper PISA 2022 Latinoamérica - Ignacio.md`.
