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

test_that("the capture curve follows the priority order", {
  curve <- capture_curve(
    cancelled = c(TRUE, FALSE, TRUE, FALSE),
    value     = c(100, 500, 300, 100),
    priority  = c(1, 2, 4, 3)
  )
  expect_equal(curve$captured, c(0.75, 0.75, 0.75, 1))
  expect_equal(captured_at(curve, 0.5), 0.75)
})
