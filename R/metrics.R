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
