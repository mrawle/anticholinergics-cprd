# CPRD ANTICHOLINERGIC MEDICATION ANALYSES
Python, Stata &amp; R Code for CPRD analyses on anticholinergic medications.

**Consists of multiple files:**

Drug cleaning pipeline for CPRD (Python & Stata)
   -
   - Run Python Loops ACBS_ARS_AURUM_Filtering & ACBS_ARS_GOLD_Filtering
   - Run Stata Loops Drug Cleaning Loop (AURUM) & Drug Cleaning Loop (GOLD)
   - Run Python Cap_Max_DDDs

     
Electonic frailty index 2 calculation for CPRD (Python & Stata)
   -
   _Note this is set to calculate from X years before the dementia index date, but alternatively can be formatted to calculate from another date of the users choosing_
   - Run Python Loops eFI2_aurum_filtering-checkpoint & eFI2_gold_filtering-checkpoint
   - Run Stata Loops for efi2-polypharmacy-aurum-certdementia & efi2-polypharmacy-gold-certdementia
   - Run Stata Loops for efi2-master-aurum-certdementia & efi2-master-gold-certdementia
     
   
Dementia diagnosis for CPRD (Python & Stata)
   -
   - Run Python Loops dementia-diagnosis-aurum & dementia-diagnosis-gold
   - Run Stata Code combine_validate_dementia_aurum & combine_validate_dementia_gold
     
   
Delirium diagnosis for CPRD (Python & Stata)
   -
   - Run Python Loops delirium-diagnosis-aurum-checkpoint & delirium-diagnosis-gold-checkpoint
   - Run Stata Code combine_validate_delirium_aurum & combine_validate_delirium_gold
     

Eligibility for CPRD / HES (Python)
   -
   _Note these eligibility thresholds require HES and ONS data. Gold eligibility relaxed to not include UTS so it is comparible with CPRD Aurum_
   - Run Python Code eligibility-dates-aurum & eligibility-dates-gold-relaxed
     

Descriptive analysis, tables and graphs (Python, Stata & R)
   -
   - Run Python Code 1to1match (to create control group)
   - Run Stata Code descriptives_building_cohort.do, note this should be changed to capture appropriate periods for sensitivity analyses
   - Run R files for alluvials, bars, heatmaps and margins plots (required modules noted in script): note margins drawn manually from stata rather than recalculating in R (supressed from this file to avoid decensoring)
     
   
Case-control analysis, dementia and anticholinergics (Python, Stata & R)
   -
   - Run
     
   
Case-control analysis, delirium and anticholinergics (Python, Stata & R)
   -
   - Run
     
   

