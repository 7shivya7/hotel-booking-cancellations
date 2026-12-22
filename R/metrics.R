# Summaries used in the slides and the README.

LATE_DAYS <- 28 # a cancellation inside the last four weeks counts as late

# Bookings, cancellation rate and room value for any grouping.
summarise_cancellations <- function(bookings, ...) {
  bookings |>
    group_by(...) |>
    summarise(
      bookings        = n(),
      rate            = mean(cancelled),
      cancelled_value = sum(value[cancelled]), # before `value` becomes a total
      value           = sum(value),
      .groups = "drop"
    )
}

# The same summary with every row, and without the repeated ones.
compare_without_repeats <- function(bookings, ...) {
  bind_rows(
    "All rows"        = summarise_cancellations(bookings, ...),
    "Without repeats" = summarise_cancellations(distinct(bookings), ...),
    .id = "rows"
  )
}

# Share of cancellations by how many weeks of notice they gave.
notice_by_week <- function(bookings, max_weeks = 26) {
  bookings |>
    filter(!is.na(notice_days)) |>
    count(week = pmin(notice_days %/% 7, max_weeks)) |>
    mutate(share = n / sum(n))
}

# Bookings that are still on the books `days` before arrival.
#
# This is what the hotel can see at that moment: bookings made later don't
# exist yet, and bookings already cancelled are gone. Whatever is still marked
# as cancelled here fell through after that point.
still_live <- function(bookings, days = LATE_DAYS) {
  filter(bookings, lead_time >= days, is.na(notice_days) | notice_days < days)
}

# Cancellation rates with 95% intervals, from resampling arrival dates.
#
# Bookings for the same date tend to cancel together (a group, an event), so
# treating each booking as independent would make the intervals too narrow.
rate_intervals <- function(bookings, ..., reps = 1000) {
  set.seed(2017)
  dates <- as.character(unique(bookings$arrival))
  # How many times each date (row) is drawn in each resample (column)
  draws <- rmultinom(reps, length(dates), rep(1, length(dates)))
  rownames(draws) <- dates

  bookings |>
    group_by(...) |>
    group_modify(\(group, key) {
      daily <- summarise(group, total = n(), lost = sum(cancelled), .by = arrival)
      times_drawn <- draws[as.character(daily$arrival), ]
      rates <- colSums(times_drawn * daily$lost) / colSums(times_drawn * daily$total)
      tibble(
        rate = mean(group$cancelled),
        low  = quantile(rates, 0.025, names = FALSE),
        high = quantile(rates, 0.975, names = FALSE)
      )
    }) |>
    ungroup()
}

# How many bookings and months the reconfirmation test needs.
# `drop` is the smallest relative improvement worth detecting.
plan_test <- function(live_online, drop = 0.2) {
  lost_late <- coalesce(live_online$notice_days < 14, FALSE) |
    live_online$reservation_status == "No-Show"
  baseline  <- mean(lost_late)
  target    <- baseline * (1 - drop)
  bookings  <- 2 * ceiling(power.prop.test(p1 = baseline, p2 = target, power = 0.8)$n)
  per_month <- nrow(live_online) / n_distinct(floor_date(live_online$arrival, "month"))

  list(
    baseline = baseline, target = target, bookings = bookings,
    per_month = per_month, months = ceiling(bookings / per_month)
  )
}
