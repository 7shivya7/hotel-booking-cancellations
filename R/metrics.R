# Summaries used in the slides and the README.

LATE_DAYS <- 28 # a cancellation inside the last four weeks counts as late

#' Bookings, cancellation rate and room value for any grouping.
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

#' Run one summary on all rows and again without the repeated ones.
compare_without_repeats <- function(bookings, summary_fn, ...) {
  list("All rows" = bookings, "Without repeats" = distinct(bookings)) |>
    map(summary_fn, ...) |>
    list_rbind(names_to = "rows")
}

#' Share of cancellations by how many weeks of notice they gave.
notice_by_week <- function(bookings, max_weeks = 26) {
  bookings |>
    filter(!is.na(notice_days)) |>
    count(week = pmin(notice_days %/% 7, max_weeks)) |>
    mutate(share = n / sum(n))
}

#' Bookings that are still on the books `days` before arrival.
#'
#' This is what the hotel can see at that moment: bookings made later don't
#' exist yet, and bookings already cancelled are gone. Whatever is still marked
#' as cancelled here fell through after that point.
still_live <- function(bookings, days = LATE_DAYS) {
  filter(bookings, lead_time >= days, is.na(notice_days) | notice_days < days)
}

#' Cancellation rates with 95% intervals, from resampling arrival dates.
#'
#' Bookings for the same date tend to cancel together (a group, an event), so
#' treating each booking as independent would make the intervals too narrow.
rate_intervals <- function(bookings, ..., reps = 1000, seed = 2017) {
  set.seed(seed)
  dates <- unique(bookings$arrival)
  # times each date is drawn in each resample: one row per date, one column per rep
  draws <- rmultinom(reps, length(dates), rep(1, length(dates)))

  bookings |>
    group_by(...) |>
    group_modify(\(cell, key) {
      day       <- factor(match(cell$arrival, dates), levels = seq_along(dates))
      total     <- as.vector(table(day))
      cancelled <- as.vector(table(day[cell$cancelled]))
      resampled <- colSums(draws * cancelled) / colSums(draws * total)
      tibble(
        bookings = nrow(cell),
        rate     = mean(cell$cancelled),
        low      = quantile(resampled, 0.025, names = FALSE),
        high     = quantile(resampled, 0.975, names = FALSE)
      )
    }) |>
    ungroup()
}

#' Size of the reconfirmation test: how many bookings, and how many months.
#'
#' `drop` is the smallest relative improvement worth detecting.
plan_test <- function(live_online, drop = 0.2, power = 0.8) {
  last_minute <- with(
    live_online,
    coalesce(notice_days < 14, FALSE) | reservation_status == "No-Show"
  )
  baseline  <- mean(last_minute)
  per_group <- ceiling(power.prop.test(p1 = baseline, p2 = baseline * (1 - drop), power = power)$n)
  months    <- n_distinct(floor_date(live_online$arrival, "month"))
  per_month <- nrow(live_online) / months
  list(
    baseline = baseline, target = baseline * (1 - drop), drop = drop,
    per_group = per_group, per_month = per_month,
    months = ceiling(2 * per_group / per_month)
  )
}
