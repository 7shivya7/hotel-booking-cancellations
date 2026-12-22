# Puts the pieces together. Everything the slides and README quote comes from
# the list this returns.

CONTACT_SHARE <- 0.2 # how many bookings the hotel could realistically contact

run_model <- function(bookings, cutoff = as.Date("2017-01-01")) {
  split  <- split_by_arrival(add_features(bookings), cutoff)
  scores <- score_models(split)
  test   <- split$test
  risk   <- scores[["Logistic regression"]]

  curves <- list(
    "risk x value" = risk * test$value,
    "risk only"    = risk,
    "value only"   = test$value
  ) |>
    map(\(priority) capture_curve(test$cancelled, test$value, priority))

  list(
    auc         = map_dbl(scores, \(score) auc(test$cancelled, score)),
    calibration = calibrate(test$cancelled, risk),
    curves      = list_rbind(curves, names_to = "order"),
    captured    = map_dbl(curves, captured_at, CONTACT_SHARE),
    train_range = range(split$train$arrival),
    n_test      = nrow(test)
  )
}

analyse <- function(path) {
  raw      <- read_bookings(path)
  flagged  <- flag_problems(raw)
  bookings <- clean_bookings(flagged)
  known    <- filter(bookings, !is.na(channel))

  list(
    n_raw           = nrow(raw),
    removed         = flagged |> filter(!is.na(problem)) |> count(problem, sort = TRUE),
    bookings        = bookings,
    overall         = summarise_cancellations(bookings),
    daily           = summarise_cancellations(bookings, arrival),
    by_channel      = summarise_cancellations(known, channel),
    by_channel_lead = compare_without_repeats(known, summarise_cancellations, channel, lead_band),
    repeats         = compare_without_repeats(known, summarise_cancellations, channel),
    by_deposit      = summarise_cancellations(bookings, deposit_type),
    notice          = notice_by_week(bookings),
    late            = filter(bookings, notice_days < LATE_DAYS),
    model           = run_model(bookings),
    model_unique    = run_model(distinct(bookings))
  )
}

save_figures <- function(results) {
  register_fonts()
  all_rows <- filter(results$by_channel_lead, rows == "All rows")
  contact  <- filter(results$model$curves, order != "value only")

  c(
    save_figure(plot_tile_wall(results$daily), "tile-wall", height = 7, bg = YELLOW),
    save_figure(plot_lead_time(all_rows), "lead-time"),
    save_figure(plot_value(results$by_channel), "value"),
    save_figure(plot_notice(results$notice), "notice"),
    save_figure(plot_calibration(results$model$calibration), "calibration"),
    save_figure(plot_capture(contact, CONTACT_SHARE), "call-list"),
    save_figure(plot_repeats(results$repeats), "repeats")
  )
}
