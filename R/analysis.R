# Puts the pieces together. Everything the slides and README quote comes from
# the list this returns.

CONTACT_SHARE <- 0.2 # how many bookings the hotel could realistically contact

run_model <- function(bookings, cutoff = as.Date("2017-01-01")) {
  split  <- split_by_arrival(add_features(bookings), cutoff)
  scores <- score_models(split)
  test   <- split$test
  risk   <- scores[["Logistic regression"]]

  curves <- list(
    "Risk times value" = risk * test$value,
    "Room value"       = test$value,
    "Risk"             = risk
  ) |>
    map(\(priority) capture_curve(test$cancelled, test$value, priority))

  list(
    auc         = map_dbl(scores, \(score) auc(test$cancelled, score)),
    calibration = calibrate(test$cancelled, risk),
    curves      = list_rbind(curves, names_to = "order"),
    captured    = map_dbl(curves, captured_at, CONTACT_SHARE),
    n_test      = nrow(test)
  )
}

analyse <- function(path) {
  raw      <- read_bookings(path)
  flagged  <- flag_problems(raw)
  bookings <- clean_bookings(flagged)
  known    <- filter(bookings, !is.na(channel))

  online   <- filter(known, channel == "Online travel agents")
  main_two <- filter(known, channel %in% c("Online travel agents", "Direct"))

  # The same online bookings at two moments: when they are made, and once only
  # the ones that lasted until four weeks before arrival are left
  two_moments <- bind_rows(
    "When booked"                = filter(online, lead_time > 30),
    "Still booked at four weeks" = filter(still_live(online), lead_time > 30),
    .id = "moment"
  )

  list(
    n_raw         = nrow(raw),
    removed       = flagged |> filter(!is.na(problem)) |> count(problem, sort = TRUE),
    bookings      = bookings,
    n_repeats     = nrow(bookings) - nrow(distinct(bookings)),
    overall       = summarise_cancellations(bookings),
    daily         = summarise_cancellations(bookings, arrival),
    by_channel    = summarise_cancellations(known, channel),
    by_lead       = compare_without_repeats(main_two, summarise_cancellations, channel, lead_band),
    by_hotel_lead = rate_intervals(main_two, hotel, channel, lead_band),
    repeats       = compare_without_repeats(known, summarise_cancellations, channel),
    by_deposit    = summarise_cancellations(bookings, deposit_type),
    notice        = notice_by_week(bookings),
    late          = filter(bookings, notice_days < LATE_DAYS),
    moments       = rate_intervals(two_moments, moment, lead_band),
    test_plan     = plan_test(still_live(online)),
    at_booking    = run_model(bookings),
    at_four_weeks = run_model(still_live(bookings)),
    # The file records bookings as they stood the day before arrival, so check
    # the model on the ones that were never edited
    at_booking_unedited  = run_model(filter(bookings, booking_changes == 0)),
    at_four_weeks_unique = run_model(still_live(distinct(bookings)))
  )
}

#' The numbers quoted in the README and slides, with the function behind each.
#' Saved to results/ and checked by the tests, so a changed result can't slip by.
headline_numbers <- function(results) {
  rate_for <- function(name, band) {
    filter(results$by_lead, channel == name, lead_band == band, rows == "All rows")$rate
  }
  still_booked <- filter(results$moments, moment == "Still booked at four weeks")$rate
  groups       <- filter(results$repeats, channel == "Groups")$rate
  online       <- "Online travel agents"

  tribble(
    ~result, ~value, ~source,
    "Bookings in the raw file", results$n_raw, "read_bookings",
    "Rows removed in cleaning", sum(results$removed$n), "flag_problems",
    "Repeated rows", results$n_repeats, "analyse",
    "Cancelled or no-show", results$overall$rate, "summarise_cancellations",
    "Room value of those bookings (euros)",
    results$overall$cancelled_value, "summarise_cancellations",
    "Online, booked 0-7 days ahead: cancelled", rate_for(online, "0-7"), "summarise_cancellations",
    "Online, booked over 180 days ahead: cancelled",
    rate_for(online, "Over 180"), "summarise_cancellations",
    "Direct, booked over 180 days ahead: cancelled",
    rate_for("Direct", "Over 180"), "summarise_cancellations",
    "Online, booked 31-90 days ahead, live at four weeks: lost", still_booked[1], "still_live",
    "Online, booked over 180 days ahead, live at four weeks: lost", still_booked[3], "still_live",
    "Groups cancelled, all rows", groups[1], "compare_without_repeats",
    "Groups cancelled, without repeats", groups[2], "compare_without_repeats",
    "Logistic regression AUC, when booked",
    results$at_booking$auc[["Logistic regression"]], "run_model",
    "Same, bookings never edited",
    results$at_booking_unedited$auc[["Logistic regression"]], "run_model",
    "Logistic regression AUC, at four weeks",
    results$at_four_weeks$auc[["Logistic regression"]], "run_model",
    "Cancelled value reached, sorted by room value",
    results$at_four_weeks$captured[["Room value"]], "capture_curve",
    "Cancelled value reached, risk times value",
    results$at_four_weeks$captured[["Risk times value"]], "capture_curve",
    "Bookings needed for the test", 2 * results$test_plan$per_group, "plan_test"
  ) |>
    mutate(value = round(value, 4))
}

save_figures <- function(results) {
  register_fonts()
  c(
    save_figure(plot_tile_wall(results$daily), "tile-wall", width = 7.4, height = 7, bg = YELLOW),
    save_figure(plot_lead_time(results$by_hotel_lead), "lead-time", width = 9.6, height = 5.2),
    save_figure(plot_value(results$by_channel), "value"),
    save_figure(plot_notice(results$notice), "notice", width = 11.4, height = 3.7),
    save_figure(plot_moments(results$moments), "four-weeks", bg = YELLOW),
    save_figure(plot_calibration(results$at_booking$calibration), "calibration", height = 6.2),
    save_figure(plot_capture(results$at_four_weeks$curves, CONTACT_SHARE), "call-list"),
    save_figure(plot_repeats(results$repeats), "repeats")
  )
}
