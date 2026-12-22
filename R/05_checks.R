# Quick checks that stop the run if something is off.
stopifnot(
  nrow(raw) == 119390, ncol(raw) == 32,
  nrow(raw) == nrow(bookings) + sum(removed$rows),
  !anyNA(bookings$arrival), !anyNA(bookings$lead_band), !anyNA(bookings$value),
  # the cancelled flag has to agree with the reservation status
  all((bookings$reservation_status == "Check-Out") == (bookings$is_canceled == 0)),
  all(bookings$notice_days >= 0, na.rm = TRUE),
  sum(by_lead$bookings) == nrow(bookings),
  abs(sum(notice$share) - 1) < 1e-9,
  # no training booking arrives in the test year
  max(train$arrival) < min(test$arrival)
)
message("All checks passed.")
