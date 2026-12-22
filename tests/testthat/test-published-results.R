# Reruns the whole analysis from the raw file and compares it with the numbers
# published in results/. Fails if the README or slides are out of date.
test_that("published numbers can be reproduced from the raw data", {
  root      <- testthat::test_path("..", "..")
  published <- read_csv(file.path(root, "results", "headline-numbers.csv"), show_col_types = FALSE)
  rebuilt   <- headline_numbers(analyse(file.path(root, "data", "hotel_bookings.csv")))

  expect_equal(rebuilt$result, published$result)
  expect_equal(rebuilt$value, published$value, tolerance = 1e-3)
})
