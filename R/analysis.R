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
    at_four_weeks_unique = run_model(still_live(distinct(bookings)))
  )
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
