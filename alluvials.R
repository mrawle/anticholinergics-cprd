library(dplyr)
library(haven)
library(ggplot2)
library(ggalluvial)
library(viridis)
library(tidyr)

df <- read_dta(
  "PATH:\\using_dtas\alluvial_chart.dta"
)

#Prep data

sankey_data <- df %>%
  mutate(
    patid = as.character(patid),
    
    pre_ddd_acbs_group = as_factor(pre_ddd_acbs_group),
    post_ddd_acbs_group = as_factor(post_ddd_acbs_group),
    
    control = factor(
      control,
      levels = c(0, 1),
      labels = c("Cases", "Controls")
    ),
    
    efi2cat = factor(
      efi2cat,
      levels = c(0, 1, 2, 3),
      labels = c(
        "Robust",
        "Mild Frailty",
        "Moderate Frailty",
        "Severe Frailty"
      )
    )
  ) %>%
  select(
    patid,
    control,
    efi2cat,
    pre_ddd_acbs_group,
    post_ddd_acbs_group
  )


# Denominator for sankeys

# Remove people with no exposure both before and after
sankey_data <- sankey_data %>%
  filter(
    !(pre_ddd_acbs_group == "No exposure" &
        post_ddd_acbs_group == "No exposure")
  )


denominators <- sankey_data %>%
  group_by(control, efi2cat) %>%
  summarise(
    total_patients = n_distinct(patid),
    .groups = "drop"
  )


# Count transitions

sankey <- sankey_data %>%
  count(
    control,
    efi2cat,
    pre_ddd_acbs_group,
    post_ddd_acbs_group
  ) %>%
  left_join(
    denominators,
    by = c("control", "efi2cat")
  ) %>%
  mutate(
    percent = 100 * n / total_patients
  )


# Remove people with no exposure both before and after
sankey <- sankey %>%
  filter(
    !(pre_ddd_acbs_group == "No exposure" &
        post_ddd_acbs_group == "No exposure")
  )


# Line breaks

sankey$pre_ddd_acbs_group <- as.character(
  sankey$pre_ddd_acbs_group
)

sankey$post_ddd_acbs_group <- as.character(
  sankey$post_ddd_acbs_group
)

sankey$pre_ddd_acbs_group[
  sankey$pre_ddd_acbs_group == "No exposure"
] <- "No\nexposure"

sankey$pre_ddd_acbs_group[
  sankey$pre_ddd_acbs_group == "Occasional exposure"
] <- "Occasional\nexposure"

sankey$pre_ddd_acbs_group[
  sankey$pre_ddd_acbs_group == "Regular exposure"
] <- "Regular\nexposure"

sankey$pre_ddd_acbs_group[
  sankey$pre_ddd_acbs_group == "Heavy exposure"
] <- "Heavy\nexposure"

sankey$pre_ddd_acbs_group[
  sankey$pre_ddd_acbs_group == "Extreme exposure"
] <- "Extreme\nexposure"


sankey$post_ddd_acbs_group[
  sankey$post_ddd_acbs_group == "No exposure"
] <- "No\nexposure"

sankey$post_ddd_acbs_group[
  sankey$post_ddd_acbs_group == "Occasional exposure"
] <- "Occasional\nexposure"

sankey$post_ddd_acbs_group[
  sankey$post_ddd_acbs_group == "Regular exposure"
] <- "Regular\nexposure"

sankey$post_ddd_acbs_group[
  sankey$post_ddd_acbs_group == "Heavy exposure"
] <- "Heavy\nexposure"

sankey$post_ddd_acbs_group[
  sankey$post_ddd_acbs_group == "Extreme exposure"
] <- "Extreme\nexposure"


# Exposure order

exposure_levels <- c(
  "No\nexposure",
  "Occasional\nexposure",
  "Regular\nexposure",
  "Heavy\nexposure",
  "Extreme\nexposure"
)

sankey$pre_ddd_acbs_group <- factor(
  sankey$pre_ddd_acbs_group,
  levels = exposure_levels
)

sankey$post_ddd_acbs_group <- factor(
  sankey$post_ddd_acbs_group,
  levels = exposure_levels
)


# Plot (with viridans)

ggplot(
  sankey,
  aes(
    axis1 = pre_ddd_acbs_group,
    axis2 = post_ddd_acbs_group,
    y = percent
  )
) +
  
  # Flow ribbons
  geom_alluvium(
    aes(fill = pre_ddd_acbs_group),
    alpha = 0.85,
    width = 0.25
  ) +
  
  # Stratum boxes, but NO text labels
  geom_stratum(
    aes(fill = after_stat(stratum)),
    width = 0.25,
    colour = "black",
    linewidth = 0.5
  ) +
  
  # Viridis colours + legend
  scale_fill_viridis_d(
    option = "D",
    drop = FALSE,
    name = "Anticholinergic\nexposure",
    labels = c(
      "No exposure",
      "Low exposure",
      "Regular exposure",
      "Heavy exposure",
      "Extreme exposure"
    )
  ) +
  
  scale_x_discrete(
    limits = c(
      "Pre-dementia",
      "Post-dementia"
    ),
    expand = c(.15, .15)
  ) +
  
  scale_y_continuous(
    limits = c(0, 100),
    breaks = seq(0, 100, 20),
    labels = function(x) paste0(x, "%")
  ) +
  
  # 2 rows × 4 columns
  facet_grid(
    control ~ efi2cat,
    scales = "fixed"
  ) +
  
  labs(
    x = NULL,
    y = "Percentage of eligible patients"
  ) +
  
  theme_classic(
    base_size = 14
  ) +
  
  theme(
    # Put the key on the right
    legend.position = "right",
    legend.title = element_text(face = "bold"),
    legend.text = element_text(size = 11),
    
    panel.grid = element_blank(),
    
    strip.background = element_blank(),
    
    strip.text = element_text(
      face = "bold",
      size = 12
    ),
    
    axis.title.y = element_text(
      angle = 90,
      vjust = 0.5,
      margin = margin(r = 10)
    ),
    
    axis.text = element_text(
      size = 11
    ),
    
    # Increase horizontal spacing between the four Sankeys
    panel.spacing.x = unit(2, "lines"),
    
    # Keep vertical spacing tight
    panel.spacing.y = unit(1, "lines"),
    
    plot.margin = margin(
      5.5,
      20,
      5.5,
      30
    )
  )
