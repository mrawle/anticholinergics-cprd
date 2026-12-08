library(dplyr)
library(haven)
library(ggplot2)
library(tidyr)
library(viridis)

# Load data
df <- read_dta("PATH://using_dtas/alluvial_chart_tg2.dta")

# Calculate mean DDD by control and frailty category
plot_data <- df %>%
  group_by(control, efi2cat) %>%
  summarise(
    Pre_Neuro      = mean(pre_ddd_acbs_neuro,  na.rm = TRUE),
    Post_Neuro     = mean(post_ddd_acbs_neuro, na.rm = TRUE),
    Pre_Cardio     = mean(pre_ddd_acbs_cardio,  na.rm = TRUE),
    Post_Cardio    = mean(post_ddd_acbs_cardio, na.rm = TRUE),
    Pre_Uro        = mean(pre_ddd_acbs_uro,  na.rm = TRUE),
    Post_Uro       = mean(post_ddd_acbs_uro, na.rm = TRUE),
    Pre_Immune     = mean(pre_ddd_acbs_immune,  na.rm = TRUE),
    Post_Immune    = mean(post_ddd_acbs_immune, na.rm = TRUE),
    Pre_Resp       = mean(pre_ddd_acbs_resp,  na.rm = TRUE),
    Post_Resp      = mean(post_ddd_acbs_resp, na.rm = TRUE),
    Pre_GI         = mean(pre_ddd_acbs_gi,  na.rm = TRUE),
    Post_GI        = mean(post_ddd_acbs_gi, na.rm = TRUE),
    Pre_Endo       = mean(pre_ddd_acbs_endo,  na.rm = TRUE),
    Post_Endo      = mean(post_ddd_acbs_endo, na.rm = TRUE),
    Pre_Rheum      = mean(pre_ddd_acbs_rheum,  na.rm = TRUE),
    Post_Rheum     = mean(post_ddd_acbs_rheum, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  
  # Convert to long format
  pivot_longer(
    cols = -c(control, efi2cat),
    names_to = c("period", "drug"),
    names_sep = "_",
    values_to = "DDD"
  ) %>%
  
  # Labels and ordering
  mutate(
    period = factor(
      period,
      levels = c("Pre", "Post"),
      labels = c("Pre", "Post")
    ),
    
    drug = factor(
      drug,
      levels = c(
        "Neuro",
        "Cardio",
        "Uro",
        "Immune",
        "Resp",
        "GI",
        "Endo",
        "Rheum"
      ),
      labels = c(
        "Neurological",
        "Cardiovascular",
        "Urological",
        "Immune",
        "Respiratory",
        "Gastrointestinal",
        "Endocrine",
        "Rheumatological"
      )
    ),
    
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
        "Mild frailty",
        "Moderate frailty",
        "Severe frailty"
      )
    )
  )

# Position the two bars around each drug category
plot_data <- plot_data %>%
  mutate(
    drug_num = as.numeric(drug),
    x = drug_num + ifelse(
      period == "Pre",
      -0.18,
      0.18
    )
  )

# Labels for Pre/Post
period_labels <- data.frame(
  x = c(
    (1:8) - 0.18,
    (1:8) + 0.18
  ),
  period = c(
    rep("Pre ", 8),
    rep("Post", 8)
  )
)

# Labels for drug categories
drug_labels <- data.frame(
  x = 1:8,
  drug = c(
    "Neur",
    "CV",
    "Uro",
    "Imm",
    "Resp",
    "GI",
    "End",
    "Rhm"
  )
)































# Plot
ggplot(
  plot_data,
  aes(
    x = x,
    y = DDD,
    fill = drug
  )
) +
  
  # Bars
  geom_col(
    width = 0.32
  ) +
  
  # Pre/Post labels
  geom_text(
    data = period_labels,
    aes(
      x = x,
      y = -0.04,
      label = period
    ),
    angle = 90,
    hjust = 1.8,
    vjust = 0.2,
    inherit.aes = FALSE,
    size = 3.2
  ) +
  
  # Drug category labels
  geom_text(
    data = drug_labels,
    aes(
      x = x+0.1,
      y = -4,
      label = drug
    ),
    inherit.aes = FALSE,
    fontface = "bold",
    size = 3
  ) +
  
  # Viridis colours
  scale_fill_viridis_d(
    option = "viridis"
  ) +
  
  # Remove standard x-axis labels
  scale_x_continuous(
    breaks = NULL,
    limits = c(0.5, 8.5),
    expand = c(0, 0)
  ) +
  
  # Allow room underneath for labels
  scale_y_continuous(
    expand = expansion(
      mult = c(0.18, 0.05)
    )
  ) +
  
  # 2 x 4 layout
  facet_grid(
    control ~ efi2cat
  ) +
  
  labs(
    x = NULL,
    y = "Mean defined daily doses"
  ) +
  
  # Allow labels to extend outside plotting area
  coord_cartesian(
    clip = "off"
  ) +
  
  theme_classic(
    base_size = 14
  ) +
  
  theme(
    # No legend
    legend.position = "none",
    
    # Facet labels
    strip.background = element_blank(),
    strip.text = element_text(
      face = "bold",
      size = 12
    ),
    
    # Remove normal x-axis text/ticks
    axis.text.x = element_blank(),
    axis.ticks.x = element_blank(),
    
    # Y-axis
    axis.title.y = element_text(
      margin = margin(r = 10)
    ),
    
    # Spacing between panels
    panel.spacing.x = unit(
      1.5,
      "lines"
    ),
    panel.spacing.y = unit(
      1,
      "lines"
    ),
    
    # Extra space underneath labels
    plot.margin = margin(
      5.5,
      20,
      45,
      30
    )
  )