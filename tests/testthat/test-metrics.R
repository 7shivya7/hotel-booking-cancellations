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

test_that("still_live keeps what the hotel could see on the day", {
  bookings <- tibble(
    id          = c("arrived", "cancelled early", "cancelled late", "booked too recently"),
    lead_time   = c(60, 60, 60, 10),
    notice_days = c(NA, 40, 5, NA)
  )
  expect_equal(still_live(bookings, days = 28)$id, c("arrived", "cancelled late"))
})

test_that("intervals surround the rate and are wider when a date cancels together", {
  dates <- as.Date("2016-01-01") + 0:49
  mixed <- expand_grid(arrival = dates, cancelled = rep(c(TRUE, FALSE), 5))
  # same overall rate, but every booking on a date does the same thing
  clustered <- mixed |> mutate(cancelled = as.integer(arrival) %% 2 == 0)

  spread <- rate_intervals(clustered)
  expect_true(spread$low < spread$rate && spread$rate < spread$high)
  expect_equal(rate_intervals(mixed)$high - rate_intervals(mixed)$low, 0)
})

test_that("a smaller effect needs a bigger test", {
  bookings <- tibble(
    arrival            = as.Date("2016-01-15") + 0:999 %% 60,
    notice_days        = rep(c(5, rep(NA, 9)), 100),
    reservation_status = rep(c("Canceled", rep("Check-Out", 9)), 100)
  )
  plan <- plan_test(bookings, drop = 0.2)
  expect_equal(plan$baseline, 0.1)
  expect_gt(plan_test(bookings, drop = 0.1)$per_group, plan$per_group)
})
