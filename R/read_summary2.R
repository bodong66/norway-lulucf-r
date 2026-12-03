library(readxl)
library(dplyr)
library(tidyr)
library(stringr)
library(purrr)

# Read the Summary2 sheet of one CRT file into a long table.
#
# Layout of Summary2 (checked for inventory years 1990 and 2024, 2026 submission):
#   K1        inventory year
#   K2        submission version, e.g. "NOR-CRT-2026-V1.0"
#   row 8     gas names in C:K
#   rows 10-57 categories in column B, values in C:K (kt CO2-eq)
#   row 59 onwards: memo items and footnotes (not read)
read_summary2 <- function(path) {

  year    <- as.integer(read_excel(path, sheet = "Summary2", range = "K1",
                                   col_names = FALSE,
                                   .name_repair = "unique_quiet")[[1]])
  version <- read_excel(path, sheet = "Summary2", range = "K2",
                        col_names = FALSE, .name_repair = "unique_quiet")[[1]]

  read_excel(path, sheet = "Summary2", range = "B10:K57",
             col_names = FALSE, col_types = "text",
             .name_repair = "unique_quiet") |>
    rename(category = 1, CO2 = 2, CH4 = 3, N2O = 4, HFCs = 5, PFCs = 6,
           mix_HFC_PFC = 7, SF6 = 8, NF3 = 9, Total = 10) |>
    mutate(category = category |>
             str_squish() |>
             str_remove("\\s*\\(\\d+\\)$")) |>   # drop footnote marks such as "(1)"
    filter(!is.na(category)) |>
    mutate(
      # "1. Energy" -> "1", "1.A.1. Energy industries" -> "1.A.1",
      # "Total (net emissions)" -> "Total"
      ipcc_code = if_else(str_starts(category, "Total"), "Total",
                          str_extract(category, "^\\d(\\.[A-Z0-9]+)*")),
      # level 1 = sector (1-6), level 2 = "1.A", level 3 = "1.A.1"
      level = if_else(ipcc_code == "Total", 0L,
                      str_count(ipcc_code, "\\.") + 1L),
      year = year,
      reporting_year = as.integer(str_extract(version, "(?<=CRT-)\\d{4}")),
      version = version
    ) |>
    pivot_longer(CO2:Total, names_to = "ghg", values_to = "raw_value") |>
    mutate(
      value = suppressWarnings(as.numeric(raw_value)),   # kt CO2-eq
      notation_key = if_else(is.na(value), raw_value, NA)
    ) |>
    select(reporting_year, version, year, ipcc_code, category, level,
           ghg, value, notation_key)
}

# Read Summary2 from every CRT file in a folder (one submission)
read_summary2_folder <- function(dir) {
  files <- list.files(dir, pattern = "^NOR-CRT.*\\.xlsx$", full.names = TRUE)
  map(files, read_summary2) |> list_rbind()
}
