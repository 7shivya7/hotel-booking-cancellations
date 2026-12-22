# A logistic regression that scores each booking's chance of cancelling.
# Trained on 2015-2016 arrivals and tested on 2017, so it is judged on bookings it never saw.
#
# Left out on purpose, because they can be filled in or changed after the booking is made
# and would leak the answer: country, assigned room, booking changes, parking,
# reservation status. Deposit type is out too, because of the odd non-refundable records.
model_data <- bookings |>
  filter(market_segment %in% main_segments) |>
  mutate(
    log_lead    = log1p(lead_time),
    segment     = relevel(factor(market_segment), ref = "Direct"),
    has_history = previous_cancellations > 0,
    month       = factor(arrival_date_month, levels = month.name)
  )

train <- filter(model_data, arrival_date_year < 2017)
test  <- filter(model_data, arrival_date_year == 2017)

model_formula <- is_canceled ~ hotel + log_lead + segment + customer_type + has_history +
  is_repeated_guest + nights + guests + adr + month

fit <- glm(model_formula, data = train, family = binomial)
test$risk <- predict(fit, test, type = "response")

# AUC: chance that a random cancelled booking scores higher than a random kept one
auc <- function(actual, score) {
  r <- rank(score); n1 <- sum(actual == 1); n0 <- sum(actual == 0)
  (sum(r[actual == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}
test_auc <- auc(test$is_canceled, test$risk)

# Same model without repeated rows
fit_unique <- glm(model_formula, data = distinct(train), family = binomial)
test_unique <- distinct(select(test, -risk))
auc_unique <- auc(test_unique$is_canceled, predict(fit_unique, test_unique, type = "response"))

# Sort 2017 bookings into five equal groups by risk score
risk_groups <- test |>
  mutate(group = ntile(risk, 5)) |>
  group_by(group) |>
  summarise(bookings = n(), predicted = mean(risk), actual = mean(is_canceled),
            cancelled = sum(is_canceled), .groups = "drop") |>
  mutate(share_of_cancellations = cancelled / sum(cancelled))
