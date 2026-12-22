bookings <- tibble(
  channel = c("Direct", "Direct", "Groups", "Groups"),
  cancelled = c(TRUE, FALSE, TRUE, TRUE),
  value = c(100, 300, 50, 50)
)

test_that("rates and values are summarised per group", {
  result <- summarise_cancellations(bookings, channel)
  expect_equal(result$rate, c(0.5, 1))
  expect_equal(result$value, c(400, 100))
  expect_equal(result$cancelled_value, c(100, 100))
})

test_that("the comparison drops repeated rows", {
  result <- compare_without_repeats(bookings, summarise_cancellations, channel)
  expect_equal(filter(result, channel == "Groups")$bookings, c(2, 1))
})

test_that("notice is counted in full weeks and capped", {
  notice <- notice_by_week(tibble(notice_days = c(0, 6, 7, 400, NA)), max_weeks = 26)
  expect_equal(notice$week, c(0, 1, 26))
  expect_equal(notice$share, c(0.5, 0.25, 0.25))
})
