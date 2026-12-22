test_that("AUC is 1 for a perfect ranking, 0 for a reversed one, 0.5 for ties", {
  cancelled <- c(FALSE, FALSE, TRUE, TRUE)
  expect_equal(auc(cancelled, c(1, 2, 3, 4)), 1)
  expect_equal(auc(cancelled, c(4, 3, 2, 1)), 0)
  expect_equal(auc(cancelled, c(1, 1, 1, 1)), 0.5)
})

test_that("no booking is in both the training and test set", {
  features <- tibble(arrival = as.Date("2016-12-30") + 0:3)
  split <- split_by_arrival(features, as.Date("2017-01-01"))
  expect_lt(max(split$train$arrival), min(split$test$arrival))
  expect_equal(nrow(split$train) + nrow(split$test), 4)
})

test_that("value reached follows the order of the call list", {
  cancelled <- c(TRUE, FALSE, TRUE, FALSE)
  value     <- c(100, 500, 300, 100)
  expect_equal(value_reached(cancelled, value, priority = c(1, 2, 4, 3), contacted = 0.5), 0.75)
  expect_equal(value_reached(cancelled, value, priority = value, contacted = 1), 1)
})
