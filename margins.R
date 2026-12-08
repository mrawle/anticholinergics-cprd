# Margins plot using existing stata margins (rather than recalculating margins in R)

# Install packages

packages <- c("ggplot2", "dplyr")

new_packages <- packages[
  !packages %in% rownames(installed.packages())
]

if (length(new_packages) > 0) {
  install.packages(new_packages)
}

library(ggplot2)
library(dplyr)


# Enter DiD estimates from stata file that has been run (manual, results supressed here)

did_data <- read.csv(text = "
drug,frailty,estimate,lower,upper
Overall ACBS,Robust,x, x, x, x...
etc
")


# Frailty order

did_data$frailty <- factor(
  did_data$frailty,
  levels = c("Robust", "Mild", "Moderate", "Severe")
)


# Drug order

drug_order <- c(
  "Overall ACBS",
  "Cardiovascular",
  "Neurological",
  "Urological",
  "Gastrointestinal",
  "Respiratory",
  "Immune System",
  "Rheumatological",
  "Endocrine"
)

did_data$drug <- factor(
  did_data$drug,
  levels = drug_order
)


# Gen plot

plot_glm <- ggplot(
  did_data,
  aes(x = frailty, y = estimate)
) +
  
  # Zero reference line
  geom_hline(
    yintercept = 0,
    linetype = "dashed",
    linewidth = 0.45,
    colour = "black"
  ) +
  
  # 95% confidence intervals
  geom_errorbar(
    aes(
      ymin = lower,
      ymax = upper
    ),
    width = 0.08,
    linewidth = 0.45,
    colour = "black"
  ) +
  
  # DiD estimates
  geom_point(
    shape = 21,
    size = 2.8,
    stroke = 0.75,
    fill = "white",
    colour = "black"
  ) +
  
  # One panel per drug category
  facet_wrap(
    ~ drug,
    ncol = 3,
    scales = "free_y"
  ) +
  
  labs(
    x = NULL,
    y = "Difference-in-differences"
  ) +
  
  theme_classic(base_size = 11) +
  
  theme(
    strip.background = element_blank(),
    
    strip.text = element_text(
      face = "bold",
      size = 11,
      colour = "black"
    ),
    
    axis.title.y = element_text(
      size = 11
    ),
    
    axis.text.x = element_text(
      angle = 45,
      hjust = 1,
      vjust = 1,
      colour = "black",
      size = 9
    ),
    
    axis.text.y = element_text(
      colour = "black",
      size = 9
    ),
    
    axis.line = element_line(
      colour = "black",
      linewidth = 0.4
    ),
    
    axis.ticks = element_line(
      colour = "black",
      linewidth = 0.4
    ),
    
    panel.spacing = grid::unit(0.8, "lines"),
    
    legend.position = "none",
    
    plot.title = element_blank(),
    
    plot.margin = margin(8, 8, 8, 8)
  )


# Save figure
ggsave(
  filename = "ACBS_GLM_DiD_all_outcomes.png",
  plot = plot_glm,
  width = 16,
  height = 9.5,
  units = "in",
  dpi = 300,
  bg = "white"
)


# Figure

print(plot_glm)