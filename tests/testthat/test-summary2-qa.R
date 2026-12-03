library(testthat)
library(dplyr)

s2 <- read.csv(here::here("data", "summary2_long.csv"))
t4 <- read.csv(here::here("data", "lulucf_table4_long.csv"))

test_that("all inventory years 1990-2024 are present for reporting year 2026", {
  yrs <- s2 |> filter(reporting_year == 2026) |> pull(year) |> unique()
  expect_setequal(yrs, 1990:2024)
})

test_that("no duplicate rows", {
  dups <- s2 |> count(reporting_year, year, ipcc_code, ghg) |> filter(n > 1)
  expect_equal(nrow(dups), 0)
})

test_that("the six sectors sum to the national total", {
  check <- s2 |>
    filter(ghg == "Total", level == 1) |>
    group_by(reporting_year, year) |>
    summarise(sum_sectors = sum(value, na.rm = TRUE), .groups = "drop") |>
    inner_join(s2 |> filter(ghg == "Total", ipcc_code == "Total") |>
                 select(reporting_year, year, total = value),
               by = c("reporting_year", "year"))
  expect_equal(check$sum_sectors, check$total, tolerance = 1e-6)
})

test_that("gases sum to the Total column", {
  check <- s2 |>
    group_by(reporting_year, year, ipcc_code) |>
    summarise(sum_gases = sum(value[ghg != "Total"], na.rm = TRUE),
              total     = first(value[ghg == "Total"]),
              .groups = "drop") |>
    filter(!is.na(total))
  expect_lt(max(abs(check$sum_gases - check$total)), 0.5)
})

test_that("LULUCF in Summary2 equals the total in Table4", {
  check <- s2 |>
    filter(reporting_year == 2026, ipcc_code == "4", ghg == "Total") |>
    select(year, summary2 = value) |>
    inner_join(t4 |> filter(code == "4", gas == "total_co2eq") |>
                 select(year, table4 = value_kt),
               by = "year")
  expect_equal(nrow(check), 35)
  expect_lt(max(abs(check$summary2 - check$table4)), 0.01)
})


test_that("all inventory years 1990-2023 are present for reporting year 2025", {
  skip_if_not(2025 %in% s2$reporting_year, "2025 submission not loaded")
  yrs <- s2 |> filter(reporting_year == 2025) |> pull(year) |> unique()
  expect_setequal(yrs, 1990:2023)
})

test_that("LULUCF recalculations match NID 2026 Table 10-28", {
  skip_if_not(2025 %in% s2$reporting_year, "2025 submission not loaded")
  
  nid_table_10_28 <- data.frame(
    year    = c(1990, 2000, 2018, 2021, 2023),
    diff_kt = c(384, 1819, 2697, 5577, 2789)
  )
  
  mine <- s2 |>
    filter(ipcc_code == "4", ghg == "Total", year %in% nid_table_10_28$year) |>
    select(reporting_year, year, value) |>
    tidyr::pivot_wider(names_from = reporting_year, values_from = value,
                       names_prefix = "r") |>
    mutate(diff_kt = r2026 - r2025) |>
    arrange(year)
  
  expect_equal(round(mine$diff_kt), nid_table_10_28$diff_kt)
})
