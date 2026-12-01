*-----------------------------------------------------------------------------------------------------------------------------------*
*---------------------DESCRIPTIVES ANALYSIS - ANTICHOLINERGIC PRESCRIPTIONS BEFORE AND AFTER DEMENTIA DIAGNOSIS---------------------*
*-----------------------------------------------------------------------------------------------------------------------------------*

***************PART ONE: CREATE WORKING DATASET****************

***AURUM***
*Start with dementia cases
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\full_matched_cohort_unabridged_drop1.dta", clear
drop if datatype=="Gold"
*Merge with validity data
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
tostring pracid, replace
*Merge with demographics data (aurum)
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\Aurum_Matched_Data\Patient\master_gender_yob.dta"
drop _merge
*Merge with demographics data (HES OP ED APC aurum)
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\aurum-demographics\hes-demographics-aurum.dta", force
drop _merge
*Merge with eFI2 data
merge 1:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2-aurum-only.dta"
drop _merge
*Drop unneeded data
drop if patid==""
drop if demcert_index==.
*Save master file
save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-aurum-master_control", replace

***GOLD***
*Start with dementia cases
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\full_matched_cohort_unabridged_drop1.dta", clear
drop if datatype=="Aurum"
*Merge with validity data
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\gold-start-end-validity-relaxed.dta"
drop _merge
*Merge with demographics data (gold)
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\GOLD 2022\patid_Extract_Patient_001\master_gender_yob.dta"
drop _merge
*Merge with demographics data (HES OP ED APC gold)
merge 1:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\gold-demographics\hes-demographics-gold.dta", force
drop _merge
*Merge with eFI2 data
merge 1:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2_only_gold.dta" 
drop _merge
*Drop unneeded data
drop if patid==""
drop if demcert_index==.
*Save master file
save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-gold-master_control", replace

*Alter pracid
tostring pracid, gen(prac2)
drop pracid
rename prac2 pracid

*Append GOLD to AURUM data for one master file
append using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-aurum-master_control"

label define gender 1 "Male" 2 "Female"
label values gender gender

save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master_demographicsfile", replace


*********PART TWO: CREATE SAMPLE (& FLOW DIAGRAM)***************

use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master_demographicsfile", clear
tab datatype

gen demyear = year(demcert_index)
drop if demyear < 2001
drop if demyear >= 2022

gen age = year(demcert_index) - yob
label variable age "Age (at dementia diagnosis)"
drop if age < 65

*drop those with information before the year 2000
*If using 6 months: drop if demcert_index <= dmy(29,6,2001)
drop if demcert_index <= dmy(1,3,2000)
tab datatype

*Drop those without 3 months of medication data prior to dementia diagnosis
drop if demcert_index - 365.25*0.25 < validstart
tab datatype

*Drop those without 3 months of medication data post dementia diagnosis
drop if demcert_index + 365.25*0.25 > validend
tab datatype

*Save this valid data sample
save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master-1ydata_demographicsfile", replace

keep patid demcert_index

save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master-1ydata_demcertonly.dta", replace

*********PART TWO-POINT-ONE: CLEAN MEDICATION DATA***************

*Merge with medication data
use "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\results-aug-2025\master_medication_files_with_ddds\working-gold-meddata.dta", clear
append using "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\results-aug-2025\master_medication_files_with_ddds\working2-aurum-meddata.dta"
drop if patid==""

*Drop unneeded variables
drop defined_onedaily_doses imputed_duration_median

*Ensure only relevant meddata included
merge m:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master-1ydata_demcertonly.dta"
drop if missing(demcert_index)

replace startdate = demcert_index if _merge==2
replace defined_totaldaily_doses = 0 if _merge==2
drop _merge

*Drop all drug data more than one year away from the dementia diagnosis, then generate a daysdiff variable to see where in the window (pre or post dementia) the prescription came
drop if demcert_index==.
gen daysdiff = startdate - demcert_index
recode daysdiff (.=0)
*drop if daysdiff > 365.25*1
*drop if daysdiff < -365.25*1

*Set periods before and after dementia (before is negative, after is positive). Period has a buffer of 90 days either side, period2 does not.
gen period=.
replace period=1 if daysdiff < -90
replace period=2 if daysdiff > 90

*Merge with master anticholinergic data to provide which drug is which scale (ARS vs ACBS) and what strength (0, 1, 2, 3)
merge m:1 drugname using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\anticholinergic-scales-for-use.dta"
drop _merge

gen acbs = 0
replace acbs = 1 if acbs_val >= 1
gen ars = 0
replace ars = 1 if ars_val >= 1

*Calculate total DDDs for each period, using ACBS and ARS
bysort patid: egen pre_ddd_acbs = total(cond(period==1 & acbs==1, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs = total(cond(period==2 & acbs==1, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars = total(cond(period==1 & ars==1, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars = total(cond(period==2 & ars==1, defined_totaldaily_doses, 0))

*Subcategorise by WHO ATC system
bysort patid: egen pre_ddd_acbs_neuro = total(cond(period==1 & acbs==1 & drugcat=="neuro", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_neuro = total(cond(period==2 & acbs==1 & drugcat=="neuro", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_neuro = total(cond(period==1 & ars==1 & drugcat=="neuro", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_neuro = total(cond(period==2 & ars==1 & drugcat=="neuro", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_uro = total(cond(period==1 & acbs==1 & drugcat=="urological", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_uro = total(cond(period==2 & acbs==1 & drugcat=="urological", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_uro = total(cond(period==1 & ars==1 & drugcat=="urological", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_uro = total(cond(period==2 & ars==1 & drugcat=="urological", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_cardio = total(cond(period==1 & acbs==1 & drugcat=="cardio", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_cardio = total(cond(period==2 & acbs==1 & drugcat=="cardio", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_cardio = total(cond(period==1 & ars==1 & drugcat=="cardio", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_cardio = total(cond(period==2 & ars==1 & drugcat=="cardio", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_endo = total(cond(period==1 & acbs==1 & drugcat=="endo", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_endo = total(cond(period==2 & acbs==1 & drugcat=="endo", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_endo = total(cond(period==1 & ars==1 & drugcat=="endo", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_endo = total(cond(period==2 & ars==1 & drugcat=="endo", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_gi = total(cond(period==1 & acbs==1 & drugcat=="gi", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_gi = total(cond(period==2 & acbs==1 & drugcat=="gi", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_gi = total(cond(period==1 & ars==1 & drugcat=="gi", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_gi = total(cond(period==2 & ars==1 & drugcat=="gi", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_immune = total(cond(period==1 & acbs==1 & drugcat=="immune", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_immune = total(cond(period==2 & acbs==1 & drugcat=="immune", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_immune = total(cond(period==1 & ars==1 & drugcat=="immune", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_immune = total(cond(period==2 & ars==1 & drugcat=="immune", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_rheum = total(cond(period==1 & acbs==1 & drugcat=="rheum", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_rheum = total(cond(period==2 & acbs==1 & drugcat=="rheum", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_rheum = total(cond(period==1 & ars==1 & drugcat=="rheum", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_rheum = total(cond(period==2 & ars==1 & drugcat=="rheum", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_resp = total(cond(period==1 & acbs==1 & drugcat=="resp", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_resp = total(cond(period==2 & acbs==1 & drugcat=="resp", defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_resp = total(cond(period==1 & ars==1 & drugcat=="resp", defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_resp = total(cond(period==2 & ars==1 & drugcat=="resp", defined_totaldaily_doses, 0))

*Calculate the above just for strong medications
*Total DDDs for ACBS and ARS based only on strength 3 drugs
bysort patid: egen pre_ddd_acbs3 = total(cond(period==1 & acbs==1 & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs3 = total(cond(period==2 & acbs==1 & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars3 = total(cond(period==1 & ars==1 & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars3 = total(cond(period==2 & ars==1 & ars_val==3, defined_totaldaily_doses, 0))

*Subcategorise by WHO ATC system based only on strength 3 drugs
bysort patid: egen pre_ddd_acbs_neuro3 = total(cond(period==1 & acbs==1 & drugcat=="neuro" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_neuro3 = total(cond(period==2 & acbs==1 & drugcat=="neuro" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_neuro3 = total(cond(period==1 & ars==1 & drugcat=="neuro" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_neuro3 = total(cond(period==2 & ars==1 & drugcat=="neuro" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_uro3 = total(cond(period==1 & acbs==1 & drugcat=="urological" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_uro3 = total(cond(period==2 & acbs==1 & drugcat=="urological" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_uro3 = total(cond(period==1 & ars==1 & drugcat=="urological" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_uro3 = total(cond(period==2 & ars==1 & drugcat=="urological" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_cardio3 = total(cond(period==1 & acbs==1 & drugcat=="cardio" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_cardio3 = total(cond(period==2 & acbs==1 & drugcat=="cardio" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_cardio3 = total(cond(period==1 & ars==1 & drugcat=="cardio" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_cardio3 = total(cond(period==2 & ars==1 & drugcat=="cardio" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_endo3 = total(cond(period==1 & acbs==1 & drugcat=="endo" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_endo3 = total(cond(period==2 & acbs==1 & drugcat=="endo" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_endo3 = total(cond(period==1 & ars==1 & drugcat=="endo" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_endo3 = total(cond(period==2 & ars==1 & drugcat=="endo" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_gi3 = total(cond(period==1 & acbs==1 & drugcat=="gi" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_gi3 = total(cond(period==2 & acbs==1 & drugcat=="gi" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_gi3 = total(cond(period==1 & ars==1 & drugcat=="gi" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_gi3 = total(cond(period==2 & ars==1 & drugcat=="gi" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_immune3 = total(cond(period==1 & acbs==1 & drugcat=="immune" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_immune3 = total(cond(period==2 & acbs==1 & drugcat=="immune" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_immune3 = total(cond(period==1 & ars==1 & drugcat=="immune" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_immune3 = total(cond(period==2 & ars==1 & drugcat=="immune" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_rheum3 = total(cond(period==1 & acbs==1 & drugcat=="rheum" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_rheum3 = total(cond(period==2 & acbs==1 & drugcat=="rheum" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_rheum3 = total(cond(period==1 & ars==1 & drugcat=="rheum" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_rheum3 = total(cond(period==2 & ars==1 & drugcat=="rheum" & ars_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_acbs_resp3 = total(cond(period==1 & acbs==1 & drugcat=="resp" & acbs_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_acbs_resp3 = total(cond(period==2 & acbs==1 & drugcat=="resp" & acbs_val==3, defined_totaldaily_doses, 0))

bysort patid: egen pre_ddd_ars_resp3 = total(cond(period==1 & ars==1 & drugcat=="resp" & ars_val==3, defined_totaldaily_doses, 0))
bysort patid: egen post_ddd_ars_resp3 = total(cond(period==2 & ars==1 & drugcat=="resp" & ars_val==3, defined_totaldaily_doses, 0))

*Keep only the first unique instance of each drugname in both period 1 and period 2
egen tag = tag(patid period drugname)
keep if tag

*Generate timegroup for sensivity analysis
gen timegroup=2
replace timegroup=1 if demcert_index < td(01jan2011)

*Group DDDs pre and post diagnosis by ACBS and ARS
gen pre_ddd_acbs_group = 0
replace pre_ddd_acbs_group = 1 if pre_ddd_acbs <= 90 & pre_ddd_acbs != 0
replace pre_ddd_acbs_group = 2 if pre_ddd_acbs >= 91 & pre_ddd_acbs <= 275
replace pre_ddd_acbs_group = 3 if pre_ddd_acbs >= 276 & pre_ddd_acbs <= 550
replace pre_ddd_acbs_group = 4 if pre_ddd_acbs >= 551

gen post_ddd_acbs_group = 0
replace post_ddd_acbs_group = 1 if post_ddd_acbs <= 90 & post_ddd_acbs != 0
replace post_ddd_acbs_group = 2 if post_ddd_acbs >= 91 & post_ddd_acbs <= 275
replace post_ddd_acbs_group = 3 if post_ddd_acbs >= 276 & post_ddd_acbs <= 550
replace post_ddd_acbs_group = 4 if post_ddd_acbs >= 551

*The same for strength three drugs only
gen pre_ddd_acbs_group3 = 0
replace pre_ddd_acbs_group3 = 1 if pre_ddd_acbs3 <= 90 & pre_ddd_acbs3 != 0
replace pre_ddd_acbs_group3 = 2 if pre_ddd_acbs3 >= 91 & pre_ddd_acbs3 <= 275
replace pre_ddd_acbs_group3 = 3 if pre_ddd_acbs3 >= 276 & pre_ddd_acbs3 <= 550
replace pre_ddd_acbs_group3 = 4 if pre_ddd_acbs3 >= 551

gen post_ddd_acbs_group3 = 0
replace post_ddd_acbs_group3 = 1 if post_ddd_acbs3 <= 90 & post_ddd_acbs3 != 0
replace post_ddd_acbs_group3 = 2 if post_ddd_acbs3 >= 91 & post_ddd_acbs3 <= 275
replace post_ddd_acbs_group3 = 3 if post_ddd_acbs3 >= 276 & post_ddd_acbs3 <= 550
replace post_ddd_acbs_group3 = 4 if post_ddd_acbs3 >= 551

*Generate tables of drug use by ACBS / ARS value and category (no use, 1-2, 3+ exposure)
bysort patid: egen pre_acbs = total(cond(period==1 & acbs==1, acbs_val, 0))
bysort patid: egen post_acbs = total(cond(period==2 & acbs==1, acbs_val, 0))

gen pre_acbs_group = pre_acbs
recode pre_acbs_group (2=1)
replace pre_acbs_group = 2 if pre_acbs >= 3
replace pre_acbs_group = 3 if pre_acbs >=5
recode pre_acbs_group (.=0)

gen post_acbs_group = post_acbs
recode post_acbs_group (2=1)
replace post_acbs_group = 2 if post_acbs >= 3
replace post_acbs_group = 3 if post_acbs >=5
recode post_acbs_group (.=0)

label define acbs_ddd 0 "No exposure" 1 "Occasional exposure" 2 "Regular exposure" 3 "Heavy exposure" 4 "Extreme exposure"
label define acbs_score 0 "No exposure" 1 "Mild exposure" 2 "Moderate exposure" 3 "Heavy exposure"
label values pre_acbs_group acbs_score
label values post_acbs_group acbs_score
label variable pre_acbs_group "Pre-dementia ACBS scores"
label variable post_acbs_group "Post-dementia ACBS scores"
label values pre_ddd_acbs_group acbs_ddd
label values post_ddd_acbs_group acbs_ddd
label values pre_ddd_acbs_group3 acbs_ddd
label values post_ddd_acbs_group3 acbs_ddd
label variable pre_ddd_acbs_group "Pre-dementia anticholinergic DDDs"
label variable post_ddd_acbs_group "Post-dementia anticholinergic DDDs"
label variable pre_ddd_acbs_group3 "Pre-dementia anticholinergic DDDs (cat 3 drugs)"
label variable post_ddd_acbs_group3 "Post-dementia anticholinergic DDDs (cat 3 drugs)"

*Generate tables of raw drug use 
bysort patid: egen pre_acbs_drugcount = total(cond(period==1 & acbs==1, 1, 0))
bysort patid: egen post_acbs_drugcount = total(cond(period==2 & acbs==1, 1, 0))
gen post_acbs_drugcount_group = post_acbs_drugcount
replace post_acbs_drugcount_group = 1 if post_acbs_drugcount == 2
replace post_acbs_drugcount_group = 2 if post_acbs_drugcount == 3
replace post_acbs_drugcount_group = 3 if post_acbs_drugcount >= 4 & post_acbs_drugcount!=.
gen pre_acbs_drugcount_group = pre_acbs_drugcount
replace pre_acbs_drugcount_group = 1 if pre_acbs_drugcount == 2
replace pre_acbs_drugcount_group = 2 if pre_acbs_drugcount == 3
replace pre_acbs_drugcount_group = 3 if pre_acbs_drugcount >= 4 & pre_acbs_drugcount!=.
label define drugcount 0 "0" 1 "1-2" 2 "2-3" 3 "4+"
label values pre_acbs_drugcount_group drugcount
label values post_acbs_drugcount_group drugcount


*Ensure those with missing drug data, or no anticholinergic prescriptions are still included
merge m:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-combined-master-1ydata_demographicsfile"
egen tagunique = tag(patid)

foreach var of varlist pre_* {
	recode `var' (.=0) if _merge==2
}

foreach var of varlist post_* {
	recode `var' (.=0) if _merge==2
}

*Create working dataset with all variables
save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-complete-meds-for-analysis_controlsandcases", replace


/**************PART THREE: ANALYSES (TABLES)*********************

use "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\results-aug-2025\combined-workflow\2026-descriptives-complete-meds-for-analysis_control", clear
gen control = 1
append using "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\results-aug-2025\combined-workflow\2026-descriptives-complete-meds-for-analysis"
replace control = 0 if control == .

*Table one: demographic characteristics (by frailty strata)
gen ethn = .
replace ethn = 1 if ethnicity=="Bangladesi" | ethnicity=="Pakistani" | ethnicity=="Indian"
replace ethn = 2 if ethnicity=="Chinese" | ethnicity=="Oth_Asian" 
replace ethn = 3 if ethnicity=="Bl_Afric" | ethnicity=="Bl_Other" | ethnicity=="Bl_Carib"
replace ethn = 4 if ethnicity=="White"
replace ethn = 5 if ethnicity=="Mixed" | ethnicity=="Other"
label define ethn 1 "South Asian" 2 "Chinese or Other Asian" 3 "Black" 4 "White" 5 "Mixed or Other"
label values ethn ethn
label variable ethn "Ethnicity"
 
gen dataty = .
replace dataty = 1 if datatype=="Gold"
replace dataty = 2 if datatype=="Aurum"
label define dataty 1 "Gold" 2 "Aurum"
label values dataty dataty
label variable dataty "Data Source"
drop datatype
rename dataty datatype

label variable pat_imd5 "Patient Level IMD Quintiles (1 = Least Deprived)"

label variable efi2cat "Frailty level (eFI2)"

label variable gender "Sex"

preserve
keep if tagunique==1

dtable age i.gender i.ethn i.pat_imd5 i.datatype i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) if control==1 sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = 218,465) title(Table 1: Demographics) export(table1.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one.docx, replace

tab drugname, by(period, nototals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = 218,465) title(Supplementary Table 1: Indivudial Medications) export(table1s.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-supplement-one.docx, replace


restore

*Table two: medication types pre and post dementia (by prescription presence)


*Table three: medication types pre and post dementia (by DDD)


*Sensitivity analyses: ?Change within individuals vs change overall as a group ?time variables ?probable dementia

**************PART THREE: ANALYSES (IMAGES)*********************/
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-complete-meds-for-analysis_controlsandcases", clear

*Keep only valid cases
egen tag_patid = tag(patid)
keep if tag_patid == 1

preserve
keep if case == 0
keep matchedcase
duplicates drop
rename matchedcase patid
gen byte control_exists = 1
tempfile controls
save `controls'
restore

merge m:1 patid using `controls', keep(master match) nogen
keep if case==0 | control_exists==1

*analysis
gen post_followup_start = demcert_index + 90
gen post_followup_end = validend
gen post_followup_days = post_followup_end - post_followup_start + 1
replace post_followup_days = . if post_followup_days <= 0

gen pre_followup_start = demcert_index - 90
gen pre_followup_end = validstart
gen pre_followup_days = pre_followup_start - pre_followup_end + 1
replace pre_followup_days = . if pre_followup_days <= 0

rename pre_ddd_acbs ddd_acbs_pre
rename post_ddd_acbs ddd_acbs_post
rename pre_followup_days followup_days_pre
rename post_followup_days followup_days_post

drop period

reshape long ddd_acbs_ followup_days_, i(patid) j(period) string

gen byte period_num = .
replace period_num = 0 if period == "pre"
replace period_num = 1 if period == "post"
label define period_lbl 0 "Pre" 1 "Post"
label values period_num period_lbl

gen log_followup_days = ln(followup_days_) if followup_days_ > 0

gen ethn = .
replace ethn = 1 if ethnicity=="Bangladesi" | ethnicity=="Pakistani" | ethnicity=="Indian"
replace ethn = 2 if ethnicity=="Chinese" | ethnicity=="Oth_Asian" 
replace ethn = 3 if ethnicity=="Bl_Afric" | ethnicity=="Bl_Other" | ethnicity=="Bl_Carib"
replace ethn = 4 if ethnicity=="White"
replace ethn = 5 if ethnicity=="Mixed" | ethnicity=="Other"
label define ethn 1 "South Asian" 2 "Chinese or Other Asian" 3 "Black" 4 "White" 5 "Mixed or Other"
label values ethn ethn
label variable ethn "Ethnicity"
 
gen dataty = .
replace dataty = 1 if datatype=="Gold"
replace dataty = 2 if datatype=="Aurum"
label define dataty 1 "Gold" 2 "Aurum"
label values dataty dataty
label variable dataty "Data Source"
drop datatype
rename dataty datatype

glm ddd_acbs_ i.case##i.period_num##i.efi2cat c.age i.gender i.ethn i.datatype, family(poisson) link(log) offset(log_followup_days) vce(cluster matchedcase)

margins case#period_num#efi2cat, expression(predict(mu)/exp(log_followup_days)*365) post
testparm i.case#i.period_num#i.efi2cat

lincom (_b[1.case#1.period_num#0.efi2cat] - _b[1.case#0.period#0.efi2cat]) - (_b[0.case#1.period_num#0.efi2cat] - _b[0.case#0.period#0.efi2cat])
lincom (_b[1.case#1.period_num#1.efi2cat] - _b[1.case#0.period#1.efi2cat]) - (_b[0.case#1.period_num#1.efi2cat] - _b[0.case#0.period#1.efi2cat])
lincom (_b[1.case#1.period_num#2.efi2cat] - _b[1.case#0.period#2.efi2cat]) - (_b[0.case#1.period_num#2.efi2cat] - _b[0.case#0.period#2.efi2cat])
lincom (_b[1.case#1.period_num#3.efi2cat] - _b[1.case#0.period#3.efi2cat]) - (_b[0.case#1.period_num#3.efi2cat] - _b[0.case#0.period#3.efi2cat])

list patid case period_num ddd_acbs_ followup_days_ in 1/20
tab period_num
bysort patid: assert _N == 2
