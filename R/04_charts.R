# The five charts in the report.
blue <- "#257de0"; orange <- "#f47230"; grey <- "#c9ced6"; ink <- "#191919"; soft <- "#5c6370"

theme_report <- theme_minimal(base_size = 13) +
  theme(
    text               = element_text(colour = ink),
    axis.text          = element_text(colour = soft),
    axis.title         = element_text(colour = soft, size = 11),
    panel.grid.minor   = element_blank(),
    panel.grid.major   = element_line(colour = "#e6e8ec", linewidth = 0.3),
    legend.position    = "top", legend.justification = "left",
    legend.title       = element_blank(), legend.margin = margin(0, 0, 0, 0),
    plot.title.position = "plot", plot.margin = margin(6, 14, 6, 6)
  )
pct <- scales::label_percent(accuracy = 1)
short_lead <- c("0-7", "8-30", "31-90", "91-180", "181-365", "Over 365")

chart_lead <- by_lead |>
  mutate(ends = lead_band %in% range(as.ordered(lead_band)),
         side = if_else(hotel == "City Hotel", -1.1, 2.1)) |>
  ggplot(aes(lead_band, rate, colour = hotel, group = hotel)) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 3) +
  geom_text(data = ~ filter(.x, ends), aes(label = pct(rate), vjust = side),
            colour = ink, size = 4, show.legend = FALSE) +
  scale_colour_manual(values = c("City Hotel" = blue, "Resort Hotel" = orange)) +
  scale_x_discrete(labels = short_lead) +
  scale_y_continuous(labels = pct, limits = c(0, 0.8), breaks = seq(0, 0.8, 0.2)) +
  labs(x = "Days between booking and arrival", y = "Bookings cancelled") +
  theme_report

chart_segment <- by_segment |>
  mutate(segment = fct_reorder(str_wrap(segment, 18), cancelled_value)) |>
  ggplot(aes(cancelled_value / 1e6, segment)) +
  geom_col(width = 0.5, fill = blue) +
  geom_text(aes(label = sprintf("\u20ac%.1fM", cancelled_value / 1e6)), hjust = -0.15, colour = ink, size = 4) +
  scale_x_continuous(limits = c(0, 11.8), breaks = seq(0, 10, 2.5), labels = \(x) paste0("\u20ac", x, "M")) +
  labs(x = "Booked value of cancelled stays", y = NULL) +
  theme_report + theme(panel.grid.major.y = element_blank())

chart_robust <- robust |>
  filter(cut %in% segment_names) |>
  mutate(cut = fct_reorder(str_wrap(cut, 18), rate_all)) |>
  pivot_longer(c(rate_all, rate_unique), names_to = "set", values_to = "rate") |>
  mutate(set = if_else(set == "rate_all", "Every row", "Repeated rows removed")) |>
  ggplot(aes(rate, cut)) +
  geom_line(aes(group = cut), colour = grey, linewidth = 1.2) +
  geom_point(aes(colour = set), size = 4) +
  scale_colour_manual(values = c("Every row" = blue, "Repeated rows removed" = orange)) +
  scale_x_continuous(labels = pct, limits = c(0, 0.7), breaks = seq(0, 0.6, 0.2)) +
  labs(x = "Bookings cancelled", y = NULL) +
  theme_report + theme(panel.grid.major.y = element_blank())

chart_notice <- notice |>
  ggplot(aes(band, share)) +
  geom_col(width = 0.5, fill = blue) +
  geom_text(aes(label = pct(share)), vjust = -0.6, colour = ink, size = 4) +
  scale_y_continuous(labels = pct, limits = c(0, 0.42), breaks = seq(0, 0.4, 0.1)) +
  labs(x = "Notice given before arrival", y = "Share of cancellations") +
  theme_report + theme(panel.grid.major.x = element_blank())

chart_risk <- risk_groups |>
  mutate(group = factor(group, labels = c("Lowest\nrisk", "2", "3", "4", "Highest\nrisk"))) |>
  ggplot(aes(group, actual)) +
  geom_col(width = 0.5, fill = blue) +
  geom_text(aes(label = pct(actual)), vjust = -0.6, colour = ink, size = 4) +
  scale_y_continuous(labels = pct, limits = c(0, 0.85), breaks = seq(0, 0.8, 0.2)) +
  labs(x = "2017 bookings in five equal groups, by predicted risk", y = "Actually cancelled") +
  theme_report + theme(panel.grid.major.x = element_blank())
