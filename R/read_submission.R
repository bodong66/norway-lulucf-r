library(readxl)
library(dplyr)
library(purrr)

# Read all CRT files of one submission and tag them with the version in cell I2
read_submission <- function(dir) {
  files <- list.files(dir, pattern = "^NOR-CRT.*\\.xlsx$", full.names = TRUE)
  version <- read_excel(files[1], sheet = "Table4", range = "I2",
                        col_names = FALSE)[[1]]
  map(files, read_table4) |>
    list_rbind() |>
    mutate(submission = version)
}
