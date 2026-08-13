# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

`DENV_DMOSS_commune` is one R project within the larger D-MOSS (Dengue MOdel forecasting Satellite-based System) project directory. This sub-repo does commune-level (finer than admin-2/district) dengue data work for Vietnam under work package WP1 of grant MR/Y004663/1 — see `../CLAUDE.md` and `../D-MOSS_project_context.md` in the parent `DENV_D-MOSS/` directory for full project background before doing any non-trivial task here.

The immediate goal of this repo is reconciling raw commune-level dengue case counts (2016–2019) against a 2024 post-administrative-merge commune shapefile, then computing incidence and eventually building a commune-level forecasting model — mirroring the more mature sibling repo `../district_dmoss/` (admin-2/district-level TSCV + forecasting pipeline), which is a useful reference for where this project's structure is headed.

## Data access — read before running anything

**The underlying data is not in this repo and is not accessible to Claude Code.** It lives on the local filesystem outside the Dropbox-synced project tree (e.g. `/Users/lshks26/Documents/DENV_DMOSS_commune_Data/`), and is deliberately excluded. When asked to write or modify data-processing code, work from the described data structure (column names, sheet layout, shapefile fields mentioned in scripts/comments) or simulated/synthetic data — do not assume you can read, list, or inspect the real files.

Known data shape (from `00_Scripts/01_commune_data_exploration.R`): - Dengue case counts: wide-format Excel, one column per ISO year-week (`YYYY-WW`), reshaped to long format with `Province`, `Commune`, `Date`, `Cases`. \~1,369 communes, 2016–2019. - Commune boundaries: shapefile with \~3,321 polygons (post-2024 administrative merge), read via `sf::st_read()` / `terra::vect()`; commune name field is `ten_xa`. - Commune names use Vietnamese diacritics and must be Unicode-normalized (NFC via `stringi::stri_trans_nfc()`) before joining/matching across the two datasets — visually identical strings from different sources can differ at the byte level.

## Project setup

- RStudio project (`DENV_DMOSS_commune.Rproj`), 2-space indent, UTF-8 encoding.
- No package manifest (no `renv.lock`/`DESCRIPTION`) — dependencies are loaded ad hoc via `library()` at the top of each script. Current dependencies: `readxl`, `tidyr`, `dplyr`, `stringr`, `stringi`, `lubridate`, `ISOweek`, `ggplot2`, `cowplot`, `terra`, `sf`.
- No test suite or lint config exists yet.

## Code structure
