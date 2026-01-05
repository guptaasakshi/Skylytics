# ============================================================================
# WEATHER DATA VISUALIZATION & FORECASTING PROJECT IN R
# ============================================================================
# Author: Data Science Portfolio
# Purpose: Complete weather analysis with ARIMA forecasting
# ============================================================================

# 1. LOAD REQUIRED LIBRARIES
# ============================================================================
library(tidyverse)      # Data manipulation & visualization
library(lubridate)      # Date/time handling
library(ggplot2)        # Advanced plotting
library(corrplot)       # Correlation heatmap
library(gridExtra)      # Arrange plots
library(forecast)       # ARIMA, auto.arima, forecast
library(tseries)        # Time series analysis

# Set working directory (adjust to your path)
setwd("C:/Users/LENOVO/Desktop/R")

# Create output directories if they don't exist
dir.create("OUTPUT_IMAGES", showWarnings = FALSE)
dir.create("OUTPUT_DATA", showWarnings = FALSE)

# 2. CREATE SAMPLE WEATHER DATASET
# ============================================================================
# If you don't have a CSV, this creates realistic sample data
create_sample_weather_data <- function() {
  
  # Create date sequence (1 year of daily data)
  dates <- seq(as.Date("2023-01-01"), as.Date("2023-12-31"), by = "day")
  
  # Generate realistic weather patterns
  set.seed(42)
  n <- length(dates)
  
  # Temperature: seasonal pattern + random variation
  temp_base <- 20 + 10 * sin(2 * pi * seq(n) / 365) # Seasonal cycle
  temperature <- temp_base + rnorm(n, mean = 0, sd = 2)
  
  # Humidity: inverse of temperature (correlated)
  humidity <- 60 + 20 * cos(2 * pi * seq(n) / 365) + rnorm(n, mean = 0, sd = 3)
  humidity <- pmax(pmin(humidity, 100), 20) # Keep between 20-100%
  
  # Pressure: slight variation
  pressure <- 1013 + rnorm(n, mean = 0, sd = 5)
  
  # Wind speed: random
  wind_speed <- abs(rnorm(n, mean = 10, sd = 4))
  
  # Create dataframe
  weather_data <- tibble(
    Date = dates,
    Temperature_C = temperature,
    Humidity_Percent = humidity,
    Pressure_hPa = pressure,
    Wind_Speed_kmh = wind_speed,
    Precipitation_mm = abs(rnorm(n, mean = 2, sd = 3))
  )
  
  # Introduce some missing values (~5%)
  missing_indices <- sample(1:n, size = round(0.05 * n), replace = FALSE)
  weather_data$Temperature_C[missing_indices] <- NA
  
  return(weather_data)
}

# Load data: Replace this with read_csv("your_file.csv") if you have your own file
weather_data <- create_sample_weather_data()

# Preview data
head(weather_data)
cat("\nDataset dimensions:", nrow(weather_data), "rows,", ncol(weather_data), "columns\n")

# 3. DATA CLEANING & PREPROCESSING
# ============================================================================
cat("\n=== DATA CLEANING ===\n")

# Remove duplicate rows
weather_data <- weather_data %>% distinct()
cat("After removing duplicates:", nrow(weather_data), "rows\n")

# Check missing values
missing_count <- colSums(is.na(weather_data))
cat("\nMissing values per column:\n")
print(missing_count)

# Handle missing values: forward fill for temperature
weather_data <- weather_data %>%
  arrange(Date) %>%
  fill(Temperature_C, .direction = "down") %>%  # Forward fill
  fill(Temperature_C, .direction = "up")        # Backward fill if needed

# Remove outliers (values > 3 standard deviations from mean)
remove_outliers <- function(x) {
  mean_val <- mean(x, na.rm = TRUE)
  sd_val <- sd(x, na.rm = TRUE)
  outlier_threshold <- 3
  x[abs((x - mean_val) / sd_val) > outlier_threshold] <- NA
  return(x)
}

weather_data <- weather_data %>%
  mutate(
    Temperature_C = remove_outliers(Temperature_C),
    Humidity_Percent = remove_outliers(Humidity_Percent)
  ) %>%
  fill(Temperature_C, Humidity_Percent, .direction = "down")

cat("Data cleaned successfully!\n")

# 4. FEATURE ENGINEERING
# ============================================================================
cat("\n=== FEATURE ENGINEERING ===\n")

weather_data <- weather_data %>%
  mutate(
    Year = year(Date),
    Month = month(Date, label = TRUE),
    Day = day(Date),
    Week = week(Date),
    DayOfWeek = wday(Date, label = TRUE),
    # Season assignment
    Season = case_when(
      month(Date) %in% c(12, 1, 2) ~ "Winter",
      month(Date) %in% c(3, 4, 5) ~ "Spring",
      month(Date) %in% c(6, 7, 8) ~ "Summer",
      month(Date) %in% c(9, 10, 11) ~ "Autumn"
    ),
    # Temperature change from previous day
    Temp_Change = Temperature_C - lag(Temperature_C),
    Month_Num = month(Date)
  )

cat("Features created: Year, Month, Season, Temp_Change\n")

# 5. SUMMARY STATISTICS FOR DASHBOARD
# ============================================================================
cat("\n=== SUMMARY STATISTICS ===\n")

summary_stats <- weather_data %>%
  summarize(
    Avg_Temperature = round(mean(Temperature_C, na.rm = TRUE), 2),
    Max_Temperature = round(max(Temperature_C, na.rm = TRUE), 2),
    Min_Temperature = round(min(Temperature_C, na.rm = TRUE), 2),
    Avg_Humidity = round(mean(Humidity_Percent, na.rm = TRUE), 2),
    Avg_Pressure = round(mean(Pressure_hPa, na.rm = TRUE), 2),
    Avg_Wind_Speed = round(mean(Wind_Speed_kmh, na.rm = TRUE), 2),
    Total_Precipitation = round(sum(Precipitation_mm, na.rm = TRUE), 2)
  )

cat("Summary Statistics:\n")
print(summary_stats)

# 6. EXPORT SUMMARY TO CSV
# ============================================================================
write_csv(summary_stats, "OUTPUT_DATA/weather_summary_stats.csv")
cat("\n✓ Summary statistics saved to: OUTPUT_DATA/weather_summary_stats.csv\n")

# 7. VISUALIZATION 1: TEMPERATURE TREND LINE GRAPH
# ============================================================================
cat("\n=== GENERATING VISUALIZATIONS ===\n")

plot1 <- ggplot(weather_data, aes(x = Date, y = Temperature_C)) +
  geom_line(color = "#FF6B6B", size = 0.8, alpha = 0.7) +
  geom_smooth(method = "loess", color = "#4ECDC4", fill = "#4ECDC4", alpha = 0.2) +
  labs(
    title = "Temperature Trend Over Time",
    subtitle = "Daily temperature with LOESS smoothing",
    x = "Date",
    y = "Temperature (°C)",
    caption = "Data Source: Weather Dataset"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 14, face = "bold", color = "#2C3E50"),
    plot.subtitle = element_text(size = 11, color = "#7F8C8D"),
    panel.grid.minor = element_blank()
  )

print(plot1)
ggsave("OUTPUT_IMAGES/01_temperature_trend.png", plot1, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/01_temperature_trend.png\n")

# 8. VISUALIZATION 2: MONTHLY AVERAGE BAR CHART
# ============================================================================
monthly_avg <- weather_data %>%
  group_by(Month) %>%
  summarize(
    Avg_Temp = mean(Temperature_C, na.rm = TRUE),
    .groups = "drop"
  )

plot2 <- ggplot(monthly_avg, aes(x = Month, y = Avg_Temp, fill = Avg_Temp)) +
  geom_col(color = "white", size = 1) +
  scale_fill_gradient(low = "#3498DB", high = "#E74C3C", name = "Avg Temp (°C)") +
  labs(
    title = "Monthly Average Temperature",
    x = "Month",
    y = "Average Temperature (°C)",
    caption = "2023 Data"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 14, face = "bold"),
    axis.text.x = element_text(angle = 45, hjust = 1),
    legend.position = "right"
  )

print(plot2)
ggsave("OUTPUT_IMAGES/02_monthly_average.png", plot2, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/02_monthly_average.png\n")

# 9. VISUALIZATION 3: SCATTER PLOT (TEMPERATURE vs HUMIDITY)
# ============================================================================
plot3 <- ggplot(weather_data, aes(x = Temperature_C, y = Humidity_Percent, color = Season)) +
  geom_point(size = 3, alpha = 0.6) +
  scale_color_manual(
    values = c("Winter" = "#3498DB", "Spring" = "#2ECC71", 
               "Summer" = "#E74C3C", "Autumn" = "#F39C12")
  ) +
  geom_smooth(method = "lm", se = FALSE, color = "gray", alpha = 0.5) +
  labs(
    title = "Temperature vs Humidity by Season",
    x = "Temperature (°C)",
    y = "Humidity (%)",
    color = "Season"
  ) +
  theme_minimal() +
  theme(plot.title = element_text(size = 14, face = "bold"))

print(plot3)
ggsave("OUTPUT_IMAGES/03_temp_vs_humidity.png", plot3, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/03_temp_vs_humidity.png\n")

# 10. VISUALIZATION 4: SEASON-WISE BOXPLOT
# ============================================================================
plot4 <- ggplot(weather_data, aes(x = Season, y = Temperature_C, fill = Season)) +
  geom_boxplot(alpha = 0.7, outlier.color = "red") +
  scale_fill_manual(
    values = c("Winter" = "#3498DB", "Spring" = "#2ECC71", 
               "Summer" = "#E74C3C", "Autumn" = "#F39C12")
  ) +
  labs(
    title = "Temperature Distribution by Season",
    x = "Season",
    y = "Temperature (°C)",
    caption = "Box plot shows median, quartiles, and outliers"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 14, face = "bold"),
    legend.position = "none"
  )

print(plot4)
ggsave("OUTPUT_IMAGES/04_season_boxplot.png", plot4, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/04_season_boxplot.png\n")

# 11. VISUALIZATION 5: TEMPERATURE DISTRIBUTION HISTOGRAM
# ============================================================================
plot5 <- ggplot(weather_data, aes(x = Temperature_C, fill = Season)) +
  geom_histogram(bins = 30, alpha = 0.7, color = "white") +
  scale_fill_manual(
    values = c("Winter" = "#3498DB", "Spring" = "#2ECC71", 
               "Summer" = "#E74C3C", "Autumn" = "#F39C12")
  ) +
  labs(
    title = "Temperature Distribution Histogram",
    x = "Temperature (°C)",
    y = "Frequency",
    fill = "Season"
  ) +
  theme_minimal() +
  theme(plot.title = element_text(size = 14, face = "bold"))

print(plot5)
ggsave("OUTPUT_IMAGES/05_temp_histogram.png", plot5, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/05_temp_histogram.png\n")

# 12. VISUALIZATION 6: CORRELATION HEATMAP
# ============================================================================
# Select numeric columns
numeric_data <- weather_data %>%
  select(Temperature_C, Humidity_Percent, Pressure_hPa, 
         Wind_Speed_kmh, Precipitation_mm) %>%
  cor(use = "complete.obs")

png("OUTPUT_IMAGES/06_correlation_heatmap.png", width = 8, height = 6, units = "in", res = 300)
corrplot(numeric_data, 
         method = "color",
         type = "upper",
         diag = TRUE,
         addCoef.col = "black",
         tl.col = "black",
         tl.cex = 1,
         col = colorRampPalette(c("#E74C3C", "white", "#3498DB"))(200),
         main = "Correlation Matrix - Weather Variables")
dev.off()
cat("✓ Saved: OUTPUT_IMAGES/06_correlation_heatmap.png\n")

# 13. VISUALIZATION 7: DAILY TEMPERATURE CHANGE
# ============================================================================
plot7 <- ggplot(weather_data, aes(x = Date, y = Temp_Change)) +
  geom_col(aes(fill = ifelse(Temp_Change > 0, "Increase", "Decrease")),
           alpha = 0.8, color = "white", size = 0.3) +
  scale_fill_manual(values = c("Increase" = "#E74C3C", "Decrease" = "#3498DB")) +
  labs(
    title = "Daily Temperature Change",
    x = "Date",
    y = "Temperature Change (°C)",
    fill = "Change Type"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 14, face = "bold"),
    axis.text.x = element_text(angle = 45, hjust = 1)
  )

print(plot7)
ggsave("OUTPUT_IMAGES/07_daily_temp_change.png", plot7, width = 10, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/07_daily_temp_change.png\n")

# 14. TIME SERIES FORECASTING WITH ARIMA
# ============================================================================
cat("\n=== TIME SERIES FORECASTING ===\n")

# Create time series object from temperature
ts_temp <- ts(weather_data$Temperature_C, 
              start = c(2023, 1), 
              frequency = 365)

# Check for stationarity (ADF test)
adf_test <- adf.test(weather_data$Temperature_C)
cat("\nADF Test p-value:", round(adf_test$p.value, 4), "\n")

# Fit ARIMA model automatically
arima_model <- auto.arima(ts_temp, 
                          seasonal = FALSE,
                          stepwise = TRUE,
                          trace = FALSE)

cat("\n")
cat("ARIMA Model Selected:\n")
print(arima_model)

# 15. FORECAST NEXT 30 DAYS
# ============================================================================
forecast_30days <- forecast(arima_model, h = 30)

cat("\n--- 30-Day Temperature Forecast ---\n")
forecast_df <- data.frame(
  Day = 1:30,
  Forecast = round(forecast_30days$mean, 2),
  Lower_95 = round(forecast_30days$lower[, 2], 2),
  Upper_95 = round(forecast_30days$upper[, 2], 2)
)

print(head(forecast_df, 10))
cat("... (showing first 10 of 30 days)\n")

# Export forecast to CSV
write_csv(forecast_df, "OUTPUT_DATA/forecast_30days.csv")
cat("\n✓ Forecast saved to: OUTPUT_DATA/forecast_30days.csv\n")

# 16. VISUALIZATION 8: ARIMA FORECAST PLOT
# ============================================================================
png("OUTPUT_IMAGES/08_arima_forecast.png", width = 12, height = 6, units = "in", res = 300)
plot(forecast_30days,
     main = "ARIMA Temperature Forecast (Next 30 Days)",
     xlab = "Time",
     ylab = "Temperature (°C)",
     flty = 1)
legend("bottomleft", 
       legend = c("Observed", "Forecast", "95% Confidence"),
       col = c("black", "blue", "light blue"),
       lty = c(1, 1, 2))
dev.off()
cat("✓ Saved: OUTPUT_IMAGES/08_arima_forecast.png\n")

# 17. ADVANCED: FORECAST VISUALIZATION WITH GGPLOT2
# ============================================================================
# Prepare data for ggplot
last_dates <- weather_data %>% tail(30) %>% pull(Date)
future_dates <- seq(max(weather_data$Date) + 1, 
                   by = "day", 
                   length.out = 30)

forecast_plot_data <- tibble(
  Date = c(last_dates, future_dates),
  Temperature = c(tail(weather_data$Temperature_C, 30), forecast_30days$mean),
  Type = c(rep("Observed", 30), rep("Forecast", 30)),
  Lower = c(rep(NA, 30), forecast_30days$lower[, 2]),
  Upper = c(rep(NA, 30), forecast_30days$upper[, 2])
)

plot8_gg <- ggplot(forecast_plot_data, aes(x = Date, y = Temperature, color = Type)) +
  geom_line(size = 1) +
  geom_ribbon(aes(ymin = Lower, ymax = Upper, fill = "95% CI"), 
              alpha = 0.2, color = NA) +
  scale_color_manual(values = c("Observed" = "#2C3E50", "Forecast" = "#E74C3C")) +
  scale_fill_manual(values = c("95% CI" = "#E74C3C")) +
  labs(
    title = "Temperature: Observed vs ARIMA Forecast",
    subtitle = "Last 30 days observed + Next 30 days forecast",
    x = "Date",
    y = "Temperature (°C)",
    color = "Data Type",
    fill = ""
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 14, face = "bold"),
    axis.text.x = element_text(angle = 45, hjust = 1)
  )

print(plot8_gg)
ggsave("OUTPUT_IMAGES/09_forecast_with_ci.png", plot8_gg, width = 12, height = 5, dpi = 300)
cat("✓ Saved: OUTPUT_IMAGES/09_forecast_with_ci.png\n")

# 18. FORECAST ACCURACY METRICS
# ============================================================================
accuracy_metrics <- accuracy(forecast_30days)
cat("\nForecast Accuracy Metrics:\n")
print(accuracy_metrics)

# 19. SUMMARY REPORT FOR DASHBOARD
# ============================================================================
cat("\n=== GENERATING DASHBOARD SUMMARY ===\n")

dashboard_summary <- tibble(
  Metric = c(
    "Data Period",
    "Total Days Analyzed",
    "Average Temperature",
    "Temperature Range",
    "Forecast Model",
    "Next 30-Day Average Forecast"
  ),
  Value = c(
    paste(min(weather_data$Date), "to", max(weather_data$Date)),
    as.character(nrow(weather_data)),
    paste(round(mean(weather_data$Temperature_C), 2), "°C"),
    paste(round(min(weather_data$Temperature_C), 2), "°C to", 
          round(max(weather_data$Temperature_C), 2), "°C"),
    as.character(arima_model),
    paste(round(mean(forecast_30days$mean), 2), "°C")
  )
)

write_csv(dashboard_summary, "OUTPUT_DATA/dashboard_summary.csv")
cat("✓ Dashboard summary saved to: OUTPUT_DATA/dashboard_summary.csv\n")

# 20. FINAL SUMMARY
# ============================================================================
cat("\n")
cat("╔═══════════════════════════════════════════════════════════════╗\n")
cat("║          WEATHER DATA ANALYSIS COMPLETE                        ║\n")
cat("╚═══════════════════════════════════════════════════════════════╝\n")
cat("\nGenerated Files:\n")
cat("📊 IMAGES (9 PNG files):\n")
cat("├── OUTPUT_IMAGES/01_temperature_trend.png\n")
cat("├── OUTPUT_IMAGES/02_monthly_average.png\n")
cat("├── OUTPUT_IMAGES/03_temp_vs_humidity.png\n")
cat("├── OUTPUT_IMAGES/04_season_boxplot.png\n")
cat("├── OUTPUT_IMAGES/05_temp_histogram.png\n")
cat("├── OUTPUT_IMAGES/06_correlation_heatmap.png\n")
cat("├── OUTPUT_IMAGES/07_daily_temp_change.png\n")
cat("├── OUTPUT_IMAGES/08_arima_forecast.png\n")
cat("└── OUTPUT_IMAGES/09_forecast_with_ci.png\n")
cat("\n📋 DATA (3 CSV files):\n")
cat("├── OUTPUT_DATA/weather_summary_stats.csv\n")
cat("├── OUTPUT_DATA/forecast_30days.csv\n")
cat("└── OUTPUT_DATA/dashboard_summary.csv\n")
cat("\n✓ Ready to integrate with HTML dashboard!\n")
