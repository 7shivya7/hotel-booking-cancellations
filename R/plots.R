# Charts. Each function takes a summary table and returns a ggplot.

COBALT <- "#1b4fa8"
YELLOW <- "#f5bd2e"
OCHRE  <- "#e09a00"
INK    <- "#14213d"
MUTED  <- "#5b6478"
PALE   <- "#c9d4e8"
TILES  <- c("#dfe8f7", "#a9c1e8", "#6b93d3", "#2f62b8", "#12336f")

label_pct  <- scales::label_percent(accuracy = 1)
label_euro <- function(x) sprintf("\u20ac%.1fM", x / 1e6)

#' Make the fonts in fonts/ available to ragg, so nobody has to install them.
register_fonts <- function(dir = "fonts") {
  if (!"Deck" %in% systemfonts::registry_fonts()$family) {
    systemfonts::register_font(
      "Deck",
      plain = file.path(dir, "Hind-Regular.ttf"),
      bold  = file.path(dir, "Hind-SemiBold.ttf")
    )
  }
}

theme_deck <- function(grid = c("y", "x", "none")) {
  grid <- match.arg(grid)
  line <- element_line(colour = "#e4e8f0", linewidth = 0.4)
  theme_minimal(base_size = 16, base_family = "Deck") +
    theme(
      text               = element_text(colour = INK),
      axis.text          = element_text(colour = MUTED, size = rel(0.9)),
      axis.title         = element_text(colour = MUTED, size = rel(0.9)),
      axis.title.x       = element_text(margin = margin(t = 8)),
      panel.grid.minor   = element_blank(),
      panel.grid.major.x = if (grid == "x") line else element_blank(),
      panel.grid.major.y = if (grid == "y") line else element_blank(),
      legend.position    = "none",
      plot.margin        = margin(12, 16, 8, 8)
    )
}

#' One tile per day of arrivals: months down, days across.
plot_tile_wall <- function(daily) {
  daily |>
    mutate(
      month = fct_rev(factor(floor_date(arrival, "month"))),
      shade = cut(rate, c(-Inf, .2, .3, .4, .5, Inf),
                  c("Under 20%", "20-30%", "30-40%", "40-50%", "Over 50%"))
    ) |>
    ggplot(aes(day(arrival), month, fill = shade)) +
    geom_tile(width = 0.88, height = 0.88) +
    scale_fill_manual(values = TILES, name = "Cancelled, by arrival date") +
    scale_x_continuous(breaks = c(1, 10, 20, 31), position = "top", expand = c(0.01, 0)) +
    scale_y_discrete(labels = \(x) {
      date <- as.Date(x)
      if_else(month(date) == 1 | date == min(date), format(date, "%b %Y"), format(date, "%b"))
    }) +
    coord_fixed() +
    labs(x = NULL, y = NULL) +
    theme_deck("none") +
    theme(
      axis.text       = element_text(colour = INK, size = 11),
      legend.position = "bottom",
      legend.title    = element_text(size = 12),
      legend.text     = element_text(size = 11),
      legend.key.size = unit(12, "pt"),
      plot.background = element_rect(fill = YELLOW, colour = NA)
    ) +
    guides(fill = guide_legend(title.position = "top", nrow = 1))
}

#' Cancellation rate by lead time, online agents against direct.
plot_lead_time <- function(by_channel_lead) {
  data <- filter(by_channel_lead, channel %in% c("Online travel agents", "Direct"))
  ends <- filter(data, lead_band %in% range(as.ordered(lead_band)))

  ggplot(data, aes(lead_band, rate, colour = channel, group = channel)) +
    geom_line(linewidth = 1.3, lineend = "round") +
    geom_point(size = 4) +
    geom_text(
      aes(label = label_pct(rate), vjust = if_else(channel == "Direct", 2.1, -1.2)),
      data = ends, colour = INK, family = "Deck", fontface = "bold", size = 5.5
    ) +
    annotate("text", x = 3.1, y = c(0.505, 0.125), label = c("Online travel agents", "Direct"),
             hjust = c(1, 0), family = "Deck", colour = INK, size = 5.5) +
    scale_colour_manual(values = c("Online travel agents" = COBALT, "Direct" = OCHRE)) +
    scale_y_continuous(labels = label_pct, limits = c(0, 0.62), breaks = seq(0, 0.6, 0.2)) +
    labs(x = "Days between booking and arrival", y = "Cancelled") +
    theme_deck()
}

#' Booked room value by channel, split into kept and cancelled.
plot_value <- function(by_channel) {
  data <- mutate(by_channel, channel = fct_reorder(channel, value))
  ggplot(data, aes(y = channel)) +
    geom_col(aes(value), fill = PALE, width = 0.56) +
    geom_col(aes(cancelled_value), fill = COBALT, width = 0.56) +
    geom_text(aes(value, label = label_euro(cancelled_value)),
              hjust = -0.15, family = "Deck", fontface = "bold", colour = INK, size = 5.5) +
    scale_x_continuous(labels = \(x) paste0("\u20ac", x / 1e6, "M"),
                       expand = expansion(c(0, 0.17))) +
    labs(x = "Room value as booked", y = NULL) +
    theme_deck("x") +
    theme(axis.text.y = element_text(colour = INK, size = rel(1.05)))
}

#' Weeks of notice, with the last four weeks picked out.
plot_notice <- function(notice) {
  last <- max(notice$week)
  ggplot(notice, aes(week, share, fill = week < LATE_DAYS / 7)) +
    geom_col(width = 0.8) +
    scale_fill_manual(values = c("TRUE" = COBALT, "FALSE" = PALE)) +
    scale_x_reverse(breaks = c(last, 20, 12, 4, 0),
                    labels = c(paste0(last, "+"), "20", "12", "4", "0")) +
    scale_y_continuous(labels = label_pct, expand = expansion(c(0, 0.08))) +
    labs(x = "Weeks before arrival", y = "Share of cancellations") +
    theme_deck()
}

#' Predicted against actual. A perfect model sits on the diagonal.
plot_calibration <- function(calibration) {
  ggplot(calibration, aes(predicted, actual)) +
    geom_abline(colour = MUTED, linetype = "44", linewidth = 0.6) +
    geom_point(size = 5, colour = COBALT) +
    annotate("text", x = 0.62, y = 0.55, label = "Perfect prediction", hjust = 0,
             family = "Deck", colour = MUTED, size = 5) +
    scale_x_continuous(labels = label_pct, breaks = seq(0, 1, 0.25)) +
    scale_y_continuous(labels = label_pct, breaks = seq(0, 1, 0.25)) +
    coord_cartesian(xlim = c(0, 0.95), ylim = c(0, 1)) +
    labs(x = "Predicted chance of cancelling", y = "Actually cancelled") +
    theme_deck()
}

#' How much cancelled value each way of ordering the call list reaches.
plot_capture <- function(curves, share) {
  at_share <- curves |>
    group_by(order) |>
    summarise(captured = captured_at(pick(contacted, captured), share))

  curves |>
    group_by(order) |>
    slice(unique(round(seq(1, n(), length.out = 300)))) |>
    ggplot(aes(contacted, captured, colour = order)) +
    geom_vline(xintercept = share, colour = MUTED, linewidth = 0.4) +
    geom_line(linewidth = 1.3) +
    geom_point(aes(share), data = at_share, size = 4) +
    geom_text(
      aes(share, label = label_pct(captured),
          hjust = if_else(order == "risk only", -0.25, 1.25),
          vjust = if_else(order == "risk only", 1.3, -0.3)),
      data = at_share, colour = INK, family = "Deck", fontface = "bold", size = 5.5
    ) +
    annotate("text", x = c(0.215, 0.5), y = c(0.94, 0.6), hjust = 0,
             label = c("Risk x room value", "Risk only"),
             family = "Deck", colour = INK, size = 5.5) +
    scale_colour_manual(values = c("risk x value" = COBALT, "risk only" = OCHRE)) +
    scale_x_continuous(labels = label_pct) +
    scale_y_continuous(labels = label_pct) +
    labs(x = "Bookings contacted", y = "Cancelled room value reached") +
    theme_deck()
}

#' Cancellation rate per channel with and without repeated rows.
plot_repeats <- function(comparison) {
  data <- mutate(comparison, channel = fct_reorder(channel, rate, max))
  ggplot(data, aes(rate, channel)) +
    geom_line(aes(group = channel), colour = PALE, linewidth = 2) +
    geom_point(aes(colour = rows), size = 5.5) +
    scale_colour_manual(values = c("All rows" = COBALT, "Without repeats" = OCHRE), name = NULL) +
    scale_x_continuous(labels = label_pct, limits = c(0, 0.65), breaks = seq(0, 0.6, 0.2)) +
    labs(x = "Cancelled", y = NULL) +
    theme_deck("x") +
    theme(legend.position = "top", legend.justification = "left",
          axis.text.y = element_text(colour = INK, size = rel(1.05)))
}

save_figure <- function(plot, name, width = 7.4, height = 5, bg = "white", dir = "figures") {
  path <- file.path(dir, paste0(name, ".png"))
  ggsave(path, plot, device = ragg::agg_png, width = width, height = height, dpi = 220, bg = bg)
  path
}
