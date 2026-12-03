# Follow-up to the R exercise in my second interview at NIBIO (2 Dec 2026).
#
# In the interview I explored an internal CRT extraction (Summary 2, all sectors)
# and solved the first task: mean CO2 emissions per sector for reporting year 2026.
# The extraction itself is not public, so here I rebuild a similar long table from
# the public CRT files and continue with further tasks I defined myself.

library(dplyr)
library(tidyr)
library(ggplot2)
library(here)

source(here("R", "read_summary2.R"))

# ---------------------------------------------------------------------------
# 0. Build the long table
# ---------------------------------------------------------------------------
# One folder per submission: data-raw/crt_2026/ (required) and
# data-raw/crt_2025/ (optional, used in task 6 to compare reporting years).
summary2 <- read_summary2_folder(here("data-raw", "crt_2026"))
stopifnot("No CRT files found in data-raw/crt_2026" = nrow(summary2) > 0)

if (dir.exists(here("data-raw", "crt_2025"))) {
  summary2 <- bind_rows(summary2, read_summary2_folder(here("data-raw", "crt_2025")))
}

dir.create(here("data"), showWarnings = FALSE)
write.csv(summary2, here("data", "summary2_long.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------
# Task 1 (from the interview): mean CO2 emissions per sector, reporting year 2026
# ---------------------------------------------------------------------------
task1 <- summary2 |>
  filter(reporting_year == 2026,
         level == 1,          # the six IPCC sectors
         ghg == "CO2",
         !is.na(value)) |>    # sector 6 "Other" has no values
  group_by(ipcc_code, category) |>
  summarise(mean_co2_kt = mean(value, na.rm = TRUE),
            n_years     = sum(!is.na(value)),
            .groups = "drop")

task1

# ---------------------------------------------------------------------------
# Task 2: what does the dataset contain?
# ---------------------------------------------------------------------------
summary2 |>
  summarise(rows            = n(),
            reporting_years = n_distinct(reporting_year),
            first_year      = min(year),
            last_year       = max(year),
            categories      = n_distinct(ipcc_code),
            gases           = n_distinct(ghg))

summary2 |> count(reporting_year, name = "rows")

# Notation keys used instead of numbers (NO, NE, NA, IE, ...)
summary2 |>
  filter(!is.na(notation_key)) |>
  count(notation_key, sort = TRUE)

# ---------------------------------------------------------------------------
# Task 3: sector totals (all gases), 1990 vs latest year
# ---------------------------------------------------------------------------
latest <- max(summary2$reporting_year)   # the newest submission in the data

sectors <- summary2 |>
  filter(reporting_year == latest, level == 1, ghg == "Total", !is.na(value))

last_year <- max(sectors$year)

task3 <- sectors |>
  filter(year %in% c(1990, last_year)) |>
  select(ipcc_code, category, year, value) |>
  pivot_wider(names_from = year, values_from = value, names_prefix = "y") |>
  mutate(change_kt  = .data[[paste0("y", last_year)]] - y1990,
         change_pct = change_kt / abs(y1990) * 100)

task3

# How much of the gross emissions does LULUCF offset?
offset <- summary2 |>
  filter(reporting_year == latest, ghg == "Total", ipcc_code %in% c("Total", "4")) |>
  select(year, ipcc_code, value) |>
  pivot_wider(names_from = ipcc_code, values_from = value) |>
  mutate(total_without_lulucf = Total - `4`,
         lulucf_offset_pct    = -`4` / total_without_lulucf * 100)

offset |> filter(year %in% c(1990, 2010, last_year))

# ---------------------------------------------------------------------------
# Task 4: which gas dominates each sector in the latest year?
# ---------------------------------------------------------------------------
task4 <- summary2 |>
  filter(reporting_year == latest, level == 1, year == last_year,
         ghg != "Total", !is.na(value)) |>
  group_by(ipcc_code, category) |>
  # share of the absolute values, so that removals (negative CO2 in LULUCF)
  # do not give shares above 100%
  mutate(share_pct = abs(value) / sum(abs(value)) * 100) |>
  slice_max(abs(value), n = 1) |>
  ungroup() |>
  select(ipcc_code, category, main_gas = ghg, value, share_pct)

task4

# ---------------------------------------------------------------------------
# Task 5: one figure, Norwegian or English labels with one setting
# ---------------------------------------------------------------------------
labels <- list(
  en = list(title = "Norway's greenhouse gas emissions by sector",
            y = "Mt CO2-eq",
            sectors = c("1" = "Energy", "2" = "Industry and product use",
                        "3" = "Agriculture", "4" = "LULUCF",
                        "5" = "Waste", "6" = "Other")),
  no = list(title = "Norges klimagassutslipp etter sektor",
            y = "Mt CO2-ekvivalenter",
            sectors = c("1" = "Energi", "2" = "Industri og produktbruk",
                        "3" = "Jordbruk", "4" = "Skog og arealbruk",
                        "5" = "Avfall", "6" = "Annet"))
)

plot_sectors <- function(data, lang = c("en", "no")) {
  lang <- match.arg(lang)
  lab  <- labels[[lang]]

  data |>
    filter(level == 1, ghg == "Total", !is.na(value)) |>
    mutate(sector = lab$sectors[ipcc_code]) |>
    ggplot(aes(year, value / 1000, fill = sector)) +
    geom_col() +
    geom_hline(yintercept = 0) +
    labs(title = lab$title, x = NULL, y = lab$y, fill = NULL) +
    theme_minimal()
}

dir.create(here("output", "figures"), recursive = TRUE, showWarnings = FALSE)
latest_data <- summary2 |> filter(reporting_year == latest)

ggsave(here("output", "figures", "08_sectors_en.png"),
       plot_sectors(latest_data, "en"), width = 9, height = 5, dpi = 300)
ggsave(here("output", "figures", "08_sectors_no.png"),
       plot_sectors(latest_data, "no"), width = 9, height = 5, dpi = 300)

# ---------------------------------------------------------------------------
# Task 6: compare reporting years (only if the 2025 submission is available)
# ---------------------------------------------------------------------------
if (n_distinct(summary2$reporting_year) > 1) {
  task6 <- summary2 |>
    filter(level == 1, ghg == "Total") |>
    select(reporting_year, ipcc_code, category, year, value) |>
    pivot_wider(names_from = reporting_year, values_from = value,
                names_prefix = "r") |>
    filter(!is.na(r2025), !is.na(r2026)) |>
    mutate(diff_kt = r2026 - r2025) |>
    arrange(desc(abs(diff_kt)))

  print(head(task6, 10))
}
