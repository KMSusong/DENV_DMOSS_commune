# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

`DENV_DMOSS_commune` is one R project within the larger D-MOSS (Dengue MOdel forecasting
Satellite-based System) project directory. This sub-repo does commune-level (finer than
admin-2/district) dengue data work for Vietnam under work package WP1 of grant MR/Y004663/1 — see
`../CLAUDE.md` and `../D-MOSS_project_context.md` in the parent `DENV_D-MOSS/` directory for full
project background before doing any non-trivial task here.

The immediate goal of this repo is reconciling raw commune-level dengue case counts (2016–2019)
against a 2024 post-administrative-merge commune shapefile, then computing incidence and
eventually building a commune-level forecasting model — mirroring the more mature sibling repo
`../district_dmoss/` (admin-2/district-level TSCV + forecasting pipeline), which is a useful
reference for where this project's structure is headed.

## Data access — read before running anything

**The underlying data is not in this repo and is not accessible to Claude Code.** It lives on the
local filesystem outside the Dropbox-synced project tree (e.g.
`/Users/lshks26/Documents/DENV_DMOSS_commune_Data/`), and is deliberately excluded. When asked to
write or modify data-processing code, work from the described data structure (column names, sheet
layout, shapefile fields mentioned in scripts/comments) or simulated/synthetic data — do not
assume you can read, list, or inspect the real files.

Known data shape (from `00_Scripts/01_commune_data_exploration.R`):
- Dengue case counts: wide-format Excel, one column per ISO year-week (`YYYY-WW`), reshaped to
  long format with `Province`, `Commune`, `Date`, `Cases`. ~1,369 communes, 2016–2019.
- Commune boundaries: shapefile with ~3,321 polygons (post-2024 administrative merge), read via
  `sf::st_read()` / `terra::vect()`; commune name field is `ten_xa`.
- Commune names use Vietnamese diacritics and must be Unicode-normalized (NFC via
  `stringi::stri_trans_nfc()`) before joining/matching across the two datasets — visually
  identical strings from different sources can differ at the byte level.

## Project setup

- RStudio project (`DENV_DMOSS_commune.Rproj`), 2-space indent, UTF-8 encoding.
- Dependencies are managed with `renv` (`renv.lock` + `renv/`, auto-activated via `.Rprofile`).
  Run `renv::restore()` after cloning or pulling to install the pinned package versions into the
  project-local library. After adding a new `library()`/`require()` call to a script, run
  `renv::snapshot()` to update `renv.lock`. Current dependencies: `readxl`, `tidyr`, `dplyr`,
  `stringr`, `stringi`, `lubridate`, `ISOweek`, `ggplot2`, `cowplot`, `terra`, `sf`.
- No test suite or lint config exists yet.

## Code structure

`00_Scripts/01_commune_data_exploration.R` is the only script and is exploratory/sequential
(intended to be run top-to-bottom interactively in RStudio, not sourced as a unit). It has three
stages:
1. Load and reshape the wide case-count Excel into long format by ISO year-week; sanity-check
   temporal coverage (weeks/year, gaps) via tile plots.
2. Load and inspect the commune shapefile (geometry type, CRS, bounding box).
3. Reconcile commune identity between the two sources: split the Vietnamese administrative-unit
   prefix (Thị trấn / Phường / Xã / Đặc khu) out of the commune name column, then diagnose and fix
   name mismatches against the shapefile's `ten_xa` field — this section is a worked debugging
   trail (raw-byte comparison, encoding checks, NFC normalization) for a real mismatch found in
   the data, useful as a template if similar mismatches recur.
