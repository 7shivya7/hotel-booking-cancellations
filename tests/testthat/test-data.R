test_that("impossible stays are flagged with a reason", {
  raw <- bind_rows(
    raw_booking(),
    raw_booking(adults = 0),
    raw_booking(stays_in_weekend_nights = 0, stays_in_week_nights = 0),
    raw_booking(adr = -5),
    raw_booking(adr = 5400),
    raw_booking(market_segment = "Undefined")
  )
  expect_equal(
    flag_problems(raw)$problem,
    c(NA, "No guests", "Zero nights", "Impossible daily rate", "Impossible daily rate",
      "Unknown channel")
  )
})

test_that("a missing child count is treated as zero, not dropped", {
  cleaned <- raw_booking(children = NA_real_) |> flag_problems() |> clean_bookings()
  expect_equal(cleaned$guests, 2)
})

test_that("value and arrival date come out right", {
  cleaned <- raw_booking() |> flag_problems() |> clean_bookings()
  expect_equal(cleaned$value, 300)
  expect_equal(cleaned$arrival, as.Date("2016-03-20"))
})

test_that("only cancellations give notice, not no-shows", {
  raw <- bind_rows(
    raw_booking(is_canceled = 1, reservation_status = "Canceled",
                reservation_status_date = as.Date("2016-03-10")),
    raw_booking(is_canceled = 1, reservation_status = "No-Show",
                reservation_status_date = as.Date("2016-03-20"))
  )
  expect_equal(clean_bookings(flag_problems(raw))$notice_days, c(10, NA))
})

test_that("lead time bands include their upper edge", {
  cleaned <- map(c(0, 7, 8, 180, 181), \(days) raw_booking(lead_time = days)) |>
    list_rbind() |>
    flag_problems() |>
    clean_bookings()
  expect_equal(as.character(cleaned$lead_band), c("0-7", "0-7", "8-30", "91-180", "Over 180"))
})
