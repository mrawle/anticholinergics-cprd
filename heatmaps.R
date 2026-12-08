library(dplyr)
library(haven)
library(ggplot2)
library(ggalluvial)
library(viridis)
library(tidyr)

df <- read_dta(
  "PATH://using_dtas/cases_only_uniques(for heatmap).dta"
)

# Count prescriptions for each drug by period

drug_freq <- df %>%
  filter(!is.na(drugname), !is.na(period)) %>%
  count(drugname, period, name = "frequency") %>%
  mutate(
    period = factor(
      period,
      levels = c(1, 2),
      labels = c("Pre-dementia", "Post-dementia")
    )
  )

# Plot

ggplot(drug_freq, aes(x = period, y = reorder(drugname, frequency), fill = frequency)) +
  geom_tile(colour = "white", linewidth = 0.3) +
  scale_fill_gradient(
    low = "white",
    high = "#440154",
    name = "Prescriptions"
  ) +
  labs(
    title =
      x = NULL,
    y = NULL
  ) +
  theme_minimal() +
  theme(
    panel.grid = element_blank(),
    axis.text.y = element_text(size = 7)
  )


--------------------------------------------------------------------------
  
  df <- read_dta(
    "PATH://using_dtas/cases_only_uniques(for heatmap).dta"
  )

# Count prescriptions for each drug by period, use top 20 only

top20<- df %>%
  filter(!is.na(drugname)) %>%
  count(drugname, name = "total_frequency") %>%
  slice_max(order_by = total_frequency, n=20, with_ties = FALSE) %>%
  pull(drugname)

drug_freq <- df %>%
  filter(drugname %in% top20, !is.na(period)) %>%
  count(drugname, period, name = "frequency") %>%
  mutate(
    period = factor(
      period,
      levels = c(1, 2),
      labels = c("Pre-dementia", "Post-dementia")
    )
  )

# Plot

ggplot(drug_freq, aes(x = period, y = reorder(drugname, frequency), fill = frequency)) +
  geom_tile(colour = "white", linewidth = 0.3) +
  scale_fill_gradient(
    low = "white",
    high = "red",
    name = "Prescriptions"
  ) +
  labs(
    title = "Drug prescription frequency before and after dementia diagnosis",
    x = NULL,
    y = "Drug"
  ) +
  theme_minimal() +
  theme(
    panel.grid = element_blank(),
    axis.text.y = element_text(size = 7)
  )





--------------------------------------------------------------------------
  library(dplyr)
library(haven)
library(ggplot2)
library(ggalluvial)
library(viridis)
library(tidyr)

df <- read_dta(
  "S:/CALIBER_21_000660/Code for Upload/Descriptives Paper/second draft/using_dtas/cases_only_uniques(for heatmap).dta"
)


# Count prescriptions for each drug by period, top 20 only

drug_changes <- df %>%
  filter(!is.na(drugname), !is.na(period)) %>%
  count(drugname, period, name = "frequency") %>%
  pivot_wider(
    names_from = period,
    values_from = frequency,
    names_prefix = "period_",
    values_fill = 0
  ) %>%
  mutate(
    change = period_2 - period_1,
    abs_change = abs(change)
  ) %>%
  slice_max(order_by = abs_change, n=20, with_ties = FALSE)

top20 <- drug_changes %>%
  pull(drugname)

drug_freq <- df %>%
  filter(drugname %in% top20, period %in% c(1,2)) %>%
  count(drugname, period, name = "frequency") %>%
  mutate(
    period = factor(
      period,
      levels = c(1, 2),
      labels = c("Pre-dementia", "Post-dementia")
    )
  ) %>%
  complete(
    drugname,
    period,
    fill = list(frequency = 0)
  )

drug_order <- drug_changes %>%
  arrange(change) %>%
  pull(drugname)

drug_freq$drugname <- factor(
  drug_freq$drugname,
  levels = drug_order
)

# Plot with names

ggplot(drug_freq, aes(x = period, y = reorder(drugname, frequency), fill = frequency)) +
  geom_tile(colour = "white", linewidth = 0.3) +
  scale_fill_gradient(
    low = "white",
    high = "#440154",
    name = "Prescriptions"
  ) +
  labs(
    x = NULL,
    y = NULL
  ) +
  theme_minimal() +
  theme(
    panel.grid = element_blank(),
    axis.text.y = element_text(size = 8)
  )



# Optional viridis gradients

scale_fill_gradientn(
  colours= c("#440154", "#3B528B", "#21918C", "#5EC962", "#FDE725"),
  