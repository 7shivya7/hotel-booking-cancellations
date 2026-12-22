# Puts the pieces together. Everything the slides and README quote comes from
# the list this returns.

CONTACT_SHARE <- 0.2 # how many bookings the hotel could realistically contact

run_model <- function(bookings) {
  split  <- split_by_arrival(add_features(bookings), cutoff = as.Date("2017-01-01"))
  scores <- score_models(split)
  test   <- split$test
  risk   <- scores[["Logistic regression"]]

  call_orders <- list(
    "Risk times value" = risk * test$value,
    "Room value"       = test$value,
    "Risk"             = risk
  )

  list(
    auc         = map_dbl(scores, \(score) auc(test$cancelled, score)),
    calibration = calibrate(test$cancelled, risk),
    reached     = map_dbl(call_orders, \(priority) {
      value_reached(test$cancelled, test$value, priority, CONTACT_SHARE)
    })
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
    by_lead       = compare_without_repeats(main_two, channel, lead_band),
    by_hotel_lead = rate_intervals(main_two, hotel, channel, lead_band),
    repeats       = compare_without_repeats(known, channel),
    by_deposit    = summarise_cancellations(bookings, deposit_type),
    notice        = notice_by_week(bookings),
    late          = filter(bookings, notice_days < LATE_DAYS),
    moments       = rate_intervals(two_moments, moment, lead_band),
    test_plan     = plan_test(still_live(online)),
    at_booking    = run_model(known),
    at_four_weeks = run_model(still_live(known)),
    # The file records bookings as they stood the day before arrival, so check
    # the model on the ones that were never edited
    at_booking_unedited  = run_model(filter(known, booking_changes == 0)),
    at_four_weeks_unique = run_model(still_live(distinct(known)))
  )
}

# The numbers quoted in the README and slides. They're saved to results/, and
# the tests recalculate them from the raw file.
headline_numbers <- function(results) {
  online  <- filter(results$by_lead, channel == "Online travel agents", rows == "All rows")
  direct  <- filter(results$by_lead, channel == "Direct", rows == "All rows")
  live    <- filter(results$moments, moment == "Still booked at four weeks")
  groups  <- filter(results$repeats, channel == "Groups")
  auc_for <- \(model) model$auc[["Logistic regression"]]

  c(
    "Bookings in the raw file"                           = results$n_raw,
    "Rows removed in cleaning"                           = sum(results$removed$n),
    "Repeated rows"                                      = results$n_repeats,
    "Share cancelled or no-show"                         = results$overall$rate,
    "Room value of those bookings, in euros"             = results$overall$cancelled_value,
    "Online, booked 0-7 days ahead: share lost"          = first(online$rate),
    "Online, booked over 180 days ahead: share lost"     = last(online$rate),
    "Direct, booked over 180 days ahead: share lost"     = last(direct$rate),
    "Online 31-90 days, live at four weeks: share lost"  = first(live$rate),
    "Online over 180 days, live at four weeks: share lost" = last(live$rate),
    "Groups: share lost, all rows"                       = first(groups$rate),
    "Groups: share lost, without repeats"                = last(groups$rate),
    "AUC when booked"                                    = auc_for(results$at_booking),
    "AUC when booked, bookings never edited"             = auc_for(results$at_booking_unedited),
    "AUC at four weeks"                                  = auc_for(results$at_four_weeks),
    "Value reached, sorted by room value"      = results$at_four_weeks$reached[["Room value"]],
    "Value reached, sorted by risk times value" =
      results$at_four_weeks$reached[["Risk times value"]],
    "Bookings needed for the test"                       = results$test_plan$bookings
  ) |>
    round(4) |>
    enframe(name = "result")
}

save_figures <- function(results) {
  register_fonts()
  save_figure(plot_tile_wall(results$daily), "tile-wall", width = 7.4, height = 7, bg = YELLOW)
  save_figure(plot_lead_time(results$by_hotel_lead), "lead-time", width = 9.6, height = 5.2)
  save_figure(plot_value(results$by_channel), "value")
  save_figure(plot_notice(results$notice), "notice", width = 11.4, height = 3.7)
  save_figure(plot_moments(results$moments), "four-weeks", bg = YELLOW)
  save_figure(plot_calibration(results$at_booking$calibration), "calibration", height = 6.2)
  save_figure(plot_call_list(results$at_four_weeks$reached), "call-list")
  save_figure(plot_repeats(results$repeats), "repeats")
}
