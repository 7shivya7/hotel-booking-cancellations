# From the project folder: Rscript tests/testthat.R
suppressPackageStartupMessages(library(tidyverse))
walk(list.files("R", full.names = TRUE), source)
testthat::test_dir("tests/testthat", env = globalenv(), stop_on_failure = TRUE)
