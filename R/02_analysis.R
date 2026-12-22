# Every table the report uses. Run after 01_clean.R.
rate_by <- function(data, ...) {
  data |>
    group_by(...) |>
    summarise(bookings = n(), cancelled = sum(is_canceled),
              rate = mean(is_canceled), .groups = "drop")
}

overall  <- rate_by(bookings)
by_hotel <- rate_by(bookings, hotel)
by_lead  <- rate_by(bookings, hotel, lead_band)

main_segments <- c("Online TA", "Offline TA/TO", "Groups", "Direct", "Corporate")
segment_names <- c("Online TA" = "Online travel agents", "Offline TA/TO" = "Offline agents and tour operators",
                   "Groups" = "Groups", "Direct" = "Direct", "Corporate" = "Corporate")

segment_table <- function(data) {
  data |>
    filter(market_segment %in% main_segments) |>
    group_by(market_segment) |>
    summarise(bookings = n(), rate = mean(is_canceled), booked = sum(value),
              cancelled_value = sum(value[is_canceled == 1]), .groups = "drop") |>
    mutate(segment = segment_names[market_segment])
}
by_segment <- segment_table(bookings)

money <- bookings |>
  summarise(booked = sum(value), cancelled = sum(value[is_canceled == 1]), share = cancelled / booked)

by_deposit <- rate_by(bookings, deposit_type)

# How much warning does the hotel get?
notice_levels <- c("0-7 days", "8-30 days", "31-90 days", "Over 90 days")
notice <- bookings |>
  filter(reservation_status == "Canceled") |>
  mutate(band = cut(notice_days, c(-Inf, 7, 30, 90, Inf), labels = notice_levels)) |>
  group_by(band) |>
  summarise(cancellations = n(), value = sum(value), .groups = "drop") |>
  mutate(share = cancellations / sum(cancellations), value_share = value / sum(value))

# Does the pattern survive without the repeated rows?
robust <- bind_rows(
  bookings        |> rate_by() |> mutate(cut = "Overall", set = "all"),
  unique_bookings |> rate_by() |> mutate(cut = "Overall", set = "unique"),
  bookings        |> filter(lead_time <= 7)  |> rate_by() |> mutate(cut = "Booked 0-7 days ahead", set = "all"),
  unique_bookings |> filter(lead_time <= 7)  |> rate_by() |> mutate(cut = "Booked 0-7 days ahead", set = "unique"),
  bookings        |> filter(lead_time > 180) |> rate_by() |> mutate(cut = "Booked over 180 days ahead", set = "all"),
  unique_bookings |> filter(lead_time > 180) |> rate_by() |> mutate(cut = "Booked over 180 days ahead", set = "unique"),
  bookings        |> filter(market_segment %in% main_segments) |> rate_by(cut = segment_names[market_segment]) |> mutate(set = "all"),
  unique_bookings |> filter(market_segment %in% main_segments) |> rate_by(cut = segment_names[market_segment]) |> mutate(set = "unique")
) |>
  select(cut, set, bookings, rate) |>
  pivot_wider(names_from = set, values_from = c(bookings, rate))
