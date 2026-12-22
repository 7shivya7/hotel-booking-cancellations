# Scoring bookings by their chance of cancelling.
#
# These columns stay out because the hotel can fill them in or change them
# after the booking is made, so they would leak the outcome: country, assigned
# room, booking changes, parking. Deposit type is out because 99% of
# non-refundable bookings are marked as cancelled, which looks like a
# recording quirk.

RISK_FORMULA <- cancelled ~ hotel + log_lead + channel + customer_type +
  has_cancelled_before + is_repeated_guest + nights + guests + adr + month

add_features <- function(bookings) {
  bookings |>
    filter(!is.na(channel)) |>
    mutate(
      log_lead             = log1p(lead_time),
      has_cancelled_before = previous_cancellations > 0,
      month                = factor(month(arrival), levels = 1:12)
    )
}

#' Train on the past, test on the future. A random split would let the model
#' learn from bookings made after the ones it is tested on.
split_by_arrival <- function(features, cutoff) {
  list(
    train = filter(features, arrival < cutoff),
    test  = filter(features, arrival >= cutoff)
  )
}

#' Area under the ROC curve, from the rank-sum formula.
#' It is the chance that a cancelled booking scores higher than a kept one.
auc <- function(cancelled, score) {
  ranks <- rank(score)
  n_yes <- sum(cancelled)
  n_no  <- sum(!cancelled)
  (sum(ranks[cancelled]) - n_yes * (n_yes + 1) / 2) / (n_yes * n_no)
}

#' Chance of cancelling for each test booking, from three models of rising
#' complexity. The simplest one is the bar the others have to clear.
score_models <- function(split) {
  baseline <- glm(cancelled ~ log_lead, data = split$train, family = binomial)
  logistic <- glm(RISK_FORMULA, data = split$train, family = binomial)
  forest   <- ranger::ranger(
    update(RISK_FORMULA, factor(cancelled) ~ .),
    data = split$train, probability = TRUE,
    num.trees = 300, min.node.size = 20, seed = 2017
  )
  list(
    "Lead time only"      = predict(baseline, split$test, type = "response"),
    "Logistic regression" = predict(logistic, split$test, type = "response"),
    "Random forest"       = predict(forest, split$test)$predictions[, "TRUE"]
  )
}

#' Predicted and actual rates in equal groups, from lowest to highest score.
calibrate <- function(cancelled, score, groups = 10) {
  tibble(cancelled, score, group = ntile(score, groups)) |>
    summarise(predicted = mean(score), actual = mean(cancelled), .by = group) |>
    arrange(group)
}

#' If staff work down a list from the highest `priority`, how much of the
#' cancelled room value have they reached at each point?
capture_curve <- function(cancelled, value, priority) {
  tibble(cancelled, value, priority) |>
    arrange(desc(priority)) |>
    transmute(
      contacted = row_number() / n(),
      captured  = cumsum(value * cancelled) / sum(value * cancelled)
    )
}

#' Read a capture curve at one point, such as the first 20% of bookings.
captured_at <- function(curve, share) {
  curve$captured[max(which(curve$contacted <= share))]
}
