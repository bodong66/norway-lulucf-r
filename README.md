# norway-lulucf-r

Reproducible R workflow for Norway's greenhouse gas emissions and removals from
land use, land-use change and forestry (LULUCF), based on the UNFCCC Common
Reporting Tables (CRT) and the municipal LULUCF accounts.

The project reads Norway's 2026 inventory submission (inventory years
1990–2024), checks the data with automated tests, reproduces parts of the
IPCC calculation chain, and analyses trends nationally and by municipality.

This is a self-initiated learning project. It is not an official product of
NIBIO, the Norwegian Environment Agency (Miljødirektoratet) or Statistics
Norway (SSB), and the results should not be used as official statistics.

## Data sources

| Data | Source | Used for |
|---|---|---|
| CRT tables, Norway 2026 submission (inventory years 1990–2024) | [UNFCCC](https://unfccc.int/documents/656068) | Table 4 (LULUCF summary), Table 4.E (settlements) and Summary2 (all sectors) |
| CRT tables, Norway 2025 submission (inventory years 1990–2023) | [UNFCCC](https://unfccc.int/documents/646059) | Summary2, to compare the two submissions (recalculations) |
| National Inventory Document (NID) 2026 | [UNFCCC](https://unfccc.int/documents/656064) | Methods, checking national totals, and checking recalculations against Table 10-28 |
| Municipal LULUCF accounts, periods 2011–2015 and 2016–2020 | [Miljødirektoratet](https://www.miljodirektoratet.no/tjenester/klimagassutslipp-arealbruk-kommuner/) (prepared by NIBIO) | Municipal emissions and removals |
| Municipality names (classification 131, 2024 version) | [SSB Klass API](https://data.ssb.no/api/klass/v1/classifications/131) | Names for municipality numbers |

Raw data files are not stored in this repository (see `data-raw/` below).
Processed data are stored as CSV files in `data/`.

## Repository structure

```
R/                       Functions: data readers and QA checks
  read_table4.R          Read CRT Table 4 (LULUCF)
  read_table4e.R         Read CRT Table 4.E (settlements)
  read_summary2.R        Read CRT Summary2 (all sectors, all gases)
  read_kommune.R         Read municipal accounts, get names from SSB
  qa_functions.R         Quality checks for Table 4 and 4.E
scripts/                 Run in order
  01_read_crt.R          Read CRT Table 4 and 4.E -> data/
  02_qa.R                Run QA checks -> output/
  03_trends.R            National trends and figures -> output/figures/
  04_kommune.R           Municipal accounts and decomposition -> data/
  06_summary2_exercise.R Summary2: sector analysis and recalculations -> data/, output/figures/
tests/testthat/          Automated tests
data-raw/                Raw data, not in the repository (see below)
  crt_2026/              CRT files, 2026 submission
  crt_2025/              CRT files, 2025 submission (optional)
  kommune/               Municipal accounts exported from the dashboard
data/                    Processed data (CSV)
output/figures/          Figures
report.qmd               Quarto report
renv.lock                Locked package versions
```

## How to reproduce

**1. Install packages.** The project uses [renv](https://rstudio.github.io/renv/).
Open the project in RStudio and run:

```r
renv::restore()
```

**2. Download the CRT tables.** Download the zip file "Norway. 2026 Common
Reporting Table (CRT)" from [UNFCCC](https://unfccc.int/documents/656068) and
unzip the xlsx files into `data-raw/crt_2026/`. The files are named
`NOR-CRT-2026-V1.0-<year>-....xlsx`, one file per inventory year (35 files).

To compare submissions (optional), download "Norway. 2025 Common Reporting
Table (CRT)" from [UNFCCC](https://unfccc.int/documents/646059) and unzip it
into `data-raw/crt_2025/` (34 files, inventory years 1990–2023).

**3. Export the municipal accounts.** The municipal accounts are published as
a Power BI dashboard without a download button. The data were exported
manually from the page "Netto utslipp og opptak", using "Export data" on the
map, with all counties selected:

| File in `data-raw/kommune/` | Filter |
|---|---|
| `kommune_lulucf_2011-2015.xlsx` | Period 2011–2015 |
| `kommune_lulucf_2016-2020.xlsx` | Period 2016–2020 |
| `kommune_lulucf_skog_2011-2015.xlsx` | Period 2011–2015, land-use category "1) Skog" |
| `kommune_lulucf_skog_2016-2020.xlsx` | Period 2016–2020, land-use category "1) Skog" |

The dashboard's default filter excludes "6) Annen utmark".

**4. Run the scripts in order:**

```r
source("scripts/01_read_crt.R")
source("scripts/02_qa.R")
source("scripts/03_trends.R")
source("scripts/04_kommune.R")
source("scripts/06_summary2_exercise.R")
```

**5. Run the tests and render the report:**

```r
testthat::test_dir("tests/testthat")
quarto::quarto_render("report.qmd")   # or click Render in RStudio
```

Steps 4 and 5 can also be run on the processed CSV files in `data/` without
downloading the raw data: the tests and the report only read from `data/`.

## Quality assurance

Automated checks in `tests/testthat/`:

**CRT tables (`test-crt-qa.R`)**

- All inventory years 1990–2024 are present, with no duplicate rows
- Subcategories sum to their parent category (tolerance 0.5 kt)
- CO2 + CH4 × 28 + N2O × 265 equals the reported CO2-eq total (AR5 GWPs)
- Only valid notation keys are used (NO, NE, IE, NA, C)
- Values have plausible magnitudes (catches unit errors)
- Table 4.E: carbon stock changes × −44/12 equal the reported net CO2
- A control test injects an error to confirm that the checks detect it

**Municipal accounts (`test-kommune-qa.R`)**

- 356 municipalities in each period, all with a name
- National totals match the dashboard (−19.77 Mt CO2-eq in 2011–2015 and
  −12.18 Mt in 2016–2020; forest land −24.81 and −18.34 Mt)
- Forest land plus other land equals the municipal total

**Summary2, all sectors (`test-summary2-qa.R`)**

- All inventory years are present (1990–2024 for the 2026 submission,
  1990–2023 for the 2025 submission), with no duplicate rows
- The six sectors sum to the national total, and the gases sum to the
  Total column
- LULUCF in Summary2 equals the LULUCF total in Table 4 (a check across tables)
- The LULUCF recalculations between the 2025 and 2026 submissions match
  Table 10-28 in NID 2026 (1990, 2000, 2018, 2021 and 2023)

## Key findings

**National inventory.** Net removals from forest land peaked at 30.2 Mt
CO2-eq in 2010 and fell to 19.1 Mt in 2024, a decline of 37%. Comparing
five-year averages, removals fell from 26.4 Mt (2006–2010) to 15.3 Mt
(2020–2024), a decline of 42%. NIBIO and the Norwegian Environment Agency
attribute the weaker sink mainly to increased harvest, natural tree mortality,
a growing share of mature and old forest with lower uptake, less silviculture
and a shrinking forest area.

Cropland (2.36 Mt CO2-eq in 2024) and settlements (1.29 Mt) are the main net
emission sources in the sector. Among land-use conversions, land converted to
settlements is the largest source (1.07 Mt CO2-eq in 2024); forest land
converted to settlements alone accounts for 0.94 Mt CO2, mainly through losses
of dead organic matter and living biomass.

**Municipal accounts.** Between 2011–2015 and 2016–2020, net emissions in the
municipal accounts increased by 7.6 Mt CO2-eq per year, and forest land
accounts for 85% of this change. The largest increases are in forest-rich
municipalities in south-eastern Norway (e.g. Aurskog-Høland, Nes, Ringerike,
Indre Østfold), several of which changed from net removals to net emissions.
Forest land also explains nearly all of the large changes in Kautokeino and
Karasjok in Finnmark; the drivers there are not yet clear.

**All sectors (Summary2, 2026 submission).** From 1990 to 2024, emissions fell
in industrial processes (−43%), waste (−52%) and agriculture (−10%), and rose
in energy (+7%). LULUCF offset 20% of the emissions from the other sectors in
1990, 47% in 2010 and 35% in 2024.

**Recalculations (2025 vs 2026 submission).** In the 2026 submission, LULUCF
was recalculated for the whole time series, with lower net removals in every
year: for example 0.4 Mt CO2-eq lower in 1990, 1.8 Mt in 2000, 2.8 Mt in 2023
and 5.6 Mt in 2021. These figures reproduce Table 10-28 in NID 2026. According
to NID 2026 (section 10.1.1.4), the main reasons are the switch from the
Yasso07 to the Yasso20 soil model, corrected living biomass losses for forest
land converted to settlements and grassland, a corrected stock-change formula
for harvested wood products, and reclassified plots. NID does not explain why
2021 changed more than other years. The other sectors changed much less, for
example agriculture (a new method for enteric fermentation in sheep).

Sources: UNFCCC CRT tables, Norway 2025 and 2026 submissions, and municipal
accounts from Miljødirektoratet (own calculations);
[NID 2026, section 10.1.1.4 and Table 10-28](https://unfccc.int/documents/656064);
[Miljødirektoratet (2024)](https://www.miljodirektoratet.no/aktuelt/nyheter/2024/oktober-2024/nye-tal-for-opptak-og-utslepp-fra-areal-i-kommunar);
[Søgaard (2024), NIBIO](https://www.skog.is/wp-content/uploads/2024/04/2024-04-20-Foredrag-fra-Norge.pdf).

## Notes and limitations

- **Municipal boundaries.** The municipal accounts use 2024 municipality
  numbers, except 1507 Ålesund, which covers the 2020–2023 municipality
  (today's 1508 Ålesund and 1580 Haram). Names are taken from SSB's
  classification 131 (2024 version); 1507 is labelled manually.
- **Municipalities without forest.** Træna (1835) and Røst (1856) have no
  forest land; their forest values are set to 0.
- **Different methods.** The municipal accounts use five-year periods and a
  different method from the national inventory, and they exclude
  "Annen utmark". Municipal totals are therefore not expected to add up to the
  CRT totals.
- **Uncertainty.** The Norwegian Environment Agency notes that municipal
  estimates of land-use change and the related emissions are uncertain.

## Summary2 exercise

This section started as an R exercise on a CRT extraction (Summary 2). The
original dataset is not public, so I rebuilt a similar long table from the
public CRT files (`R/read_summary2.R`) and continued with tasks I defined
myself (`scripts/06_summary2_exercise.R`):

1. Mean CO2 emissions per sector for reporting year 2026 (the task from the
   interview)
2. What the dataset contains: rows, years, gases and notation keys
3. Change per sector from 1990 to the latest year, and how much LULUCF offsets
   the other sectors
4. The main gas in each sector
5. One figure with Norwegian or English labels, set by one argument
   (`output/figures/08_sectors_no.png` and `08_sectors_en.png`)
6. Recalculations between the 2025 and 2026 submissions (runs only when
   `data-raw/crt_2025/` exists)

Tests in `tests/testthat/test-summary2-qa.R` check the sector and gas totals,
compare Summary2 with Table 4, and compare the recalculations with NID 2026.

### Results (2026 submission unless stated)

- **Mean CO2 per sector, 1990–2024 (task 1):** energy 33 494 kt, industrial
  processes 7 573 kt, waste 134 kt, agriculture 129 kt and LULUCF −16 168 kt
  (net removals).
- **The dataset (task 2):** 15 120 rows for the 2026 submission and 14 688 for
  the 2025 submission, with 48 categories and 9 gas columns. "NO" (not
  occurring) is by far the most common notation key.
- **Change from 1990 to 2024 (task 3):** emissions fell in waste (−52%),
  industrial processes (−43%) and agriculture (−10%), and rose in energy (+7%).
  Net removals in LULUCF grew from 10.2 to 15.4 Mt CO2-eq. LULUCF offset 20% of
  the emissions from the other sectors in 1990, 47% in 2010 and 35% in 2024.
- **Main gas per sector in 2024 (task 4):** CO2 in energy (97%), industrial
  processes (86%) and LULUCF; CH4 in agriculture (60%) and waste (82%).
- **Recalculations (task 6):** LULUCF was recalculated for the whole time
  series, with lower net removals in every year of the 2026 submission, up to
  5.6 Mt CO2-eq lower in 2021. The figures match Table 10-28 in NID 2026.

## Author

Bo Dong. Licensed under the MIT License.
