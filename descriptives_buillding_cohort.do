*---------------------DESCRIPTIVES ANALYSIS - ANTICHOLINERGIC PRESCRIPTIONS BEFORE AND AFTER DEMENTIA DIAGNOSIS---------------------*

***************PART ONE: CREATE WORKING DATASET****************

***AURUM***
*Start with dementia cases
use "PATH:\\eFI2\datasets\full_matched_cohort_unabridged_drop1.dta", clear
drop if datatype=="Gold"
*Merge with validity data
merge 1:1 patid using "PATH:\\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
tostring pracid, replace
*Merge with demographics data (aurum)
merge 1:1 patid using "PATH:\\Aurum_Matched_Data\Patient\master_gender_yob.dta"
drop _merge
*Merge with demographics data (HES OP ED APC aurum)
merge 1:1 patid using "PATH:\\aurum-demographics\hes-demographics-aurum.dta", force
drop _merge
*Merge with eFI2 data
merge 1:1 patid using "PATH:\\eFI2\datasets\efi2-aurum-only.dta"
drop _merge
*Drop unneeded data
drop if patid==""
drop if demcert_index==.
*Save master file
save "PATH:\\descriptives-aurum-master_control", replace

***GOLD***
*Start with dementia cases
use "PATH:\\eFI2\datasets\full_matched_cohort_unabridged_drop1.dta", clear
drop if datatype=="Aurum"
*Merge with validity data
merge 1:1 patid using "PATH:\\derived\gold-start-end-validity-relaxed.dta"
drop _merge
*Merge with demographics data (gold)
merge 1:1 patid using "PATH:\\patid_Extract_Patient_001\master_gender_yob.dta"
drop _merge
*Merge with demographics data (HES OP ED APC gold)
merge 1:1 patid using "PATH:\\derived\gold-demographics\hes-demographics-gold.dta", force
drop _merge
*Merge with eFI2 data
merge 1:1 patid using "PATH:\\eFI2\datasets\efi2_only_gold.dta" 
drop _merge
*Drop unneeded data
drop if patid==""
drop if demcert_index==.
*Save master file
save "PATH:\\descriptives-gold-master_control", replace

*Alter pracid
tostring pracid, gen(prac2)
drop pracid
rename prac2 pracid

*Append GOLD to AURUM data for one master file
append using "PATH:\\descriptives-aurum-master_control"

label define gender 1 "Male" 2 "Female"
label values gender gender

save "PATH:\\descriptives-combined-master_demographicsfile", replace


*********PART TWO: CREATE SAMPLE (& FLOW DIAGRAM)***************

use "PATH:\\descriptives-combined-master_demographicsfile", clear
tab datatype

gen demyear = year(demcert_index)
drop if demyear < 2001
drop if demyear >= 2022

gen age = year(demcert_index) - yob
label variable age "Age (at dementia diagnosis)"
drop if age < 65

*drop those with information before the year 2000
*If using 1year: drop if demcert_index < dmy(1,1,2001)
drop if demcert_index <= dmy(1,3,2000)
tab datatype

*Drop those without 3 months of medication data prior to dementia diagnosis, change 0.25 to 1 for main cohort
drop if demcert_index - 365.25*0.25 < validstart
tab datatype

*Drop those without 3 months of medication data post dementia diagnosis
drop if demcert_index + 365.25*0.25 > validend
tab datatype

*Save this valid data sample
save "PATH:\\descriptives-combined-master-1ydata_demographicsfile", replace

keep patid demcert_index

save "PATH:\\descriptives-combined-master-1ydata_demcertonly.dta", replace

*********PART TWO-POINT-ONE: CLEAN MEDICATION DATA***************

*Merge with medication data
use "PATH:\\master_medication_files_with_ddds\working-gold-meddata.dta", clear
append using "PATH:\\master_medication_files_with_ddds\working2-aurum-meddata.dta"
drop if patid==""

*Drop unneeded variables
drop defined_onedaily_doses imputed_duration_median

*Ensure only relevant meddata included
merge m:1 patid using "PATH:\\descriptives-combined-master-1ydata_demcertonly.dta"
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
merge m:1 drugname using "PATH:\\Anticholinergic Scales\anticholinergic-scales-for-use.dta"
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
merge m:1 patid using "PATH:\\descriptives-combined-master-1ydata_demographicsfile"
egen tagunique = tag(patid)

foreach var of varlist pre_* {
	recode `var' (.=0) if _merge==2
}

foreach var of varlist post_* {
	recode `var' (.=0) if _merge==2
}

*Create working dataset with all variables
save "PATH:\\descriptives-complete-meds-for-analysis_controlsandcases", replace


**************PART THREE: ANALYSES (TABLES)*********************

*LOAD FULL DESCRIPTIVES DATASET
use "PATH:\\Descriptives Paper\descriptives-full.dta", clear
drop _merge

*SELECT REDUCED CONTROL SAMPLE
merge m:1 patid using "PATH:\\firstgencont.dta"
drop _merge

merge m:1 patid using "PATH:\\firstgencase.dta"
drop _merge

gen firstgen = 0
replace firstgen = 1 if firstgencont==1
replace firstgen = 1 if firstgencase==1

drop if firstgen!=1

replace matchedcase = patid if missing(matchedcase)

*CONT ANALYSIS
gen ethn = .
replace ethn = 1 if ethnicity=="Bangladesi" | ethnicity=="Pakistani" | ethnicity=="Indian"
replace ethn = 2 if ethnicity=="Chinese" | ethnicity=="Oth_Asian" 
replace ethn = 3 if ethnicity=="Bl_Afric" | ethnicity=="Bl_Other" | ethnicity=="Bl_Carib"
replace ethn = 4 if ethnicity=="White"
replace ethn = 5 if ethnicity=="Mixed" | ethnicity=="Other"
replace ethn = 6 if ethn==.
label define ethn 1 "South Asian" 2 "Chinese or Other Asian" 3 "Black" 4 "White" 5 "Mixed or Other" 6 "Unknown"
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

replace timegroup = 1 if demyear <=2011
replace timegroup = 2 if demyear >=2012
keep if timegroup==2

*Table one
preserve
keep if tagunique==1
keep if case==1

dtable age i.gender i.ethn i.pat_imd5 i.datatype i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = X) title(Table 1: Demographics) export(table1tg2.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one-tg2.docx, replace

restore
preserve
keep if tagunique==1
keep if case==0
dtable age i.gender i.ethn i.pat_imd5 i.datatype i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = X) title(Table 1: Demographics) export(table1-conttg2.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one-controls-tg2.docx, replace

restore
preserve
keep if tagunique==1
*generate main dataset
expand 2
drop period
bysort patid: gen period = _n - 1
gen ddd_acbs = .
replace ddd_acbs = pre_ddd_acbs if period ==0
replace ddd_acbs = post_ddd_acbs if period ==1
label define periodlbl 0 "Pre-dementia" 1 "Post-dementia"
label values period periodlbl
tab period

*Generate margins
gen ddd_acbs_neuro = .
replace ddd_acbs_neuro = pre_ddd_acbs_neuro if period ==0
replace ddd_acbs_neuro = post_ddd_acbs_neuro if period ==1

gen ddd_acbs_cardio = .
replace ddd_acbs_cardio = pre_ddd_acbs_cardio if period ==0
replace ddd_acbs_cardio = post_ddd_acbs_cardio if period ==1

gen ddd_acbs_endo = .
replace ddd_acbs_endo = pre_ddd_acbs_endo if period ==0
replace ddd_acbs_endo = post_ddd_acbs_endo if period ==1
	
gen ddd_acbs_gi = .
replace ddd_acbs_gi = pre_ddd_acbs_gi if period ==0
replace ddd_acbs_gi = post_ddd_acbs_gi if period ==1
	
gen ddd_acbs_immune = .
replace ddd_acbs_immune = pre_ddd_acbs_immune if period ==0
replace ddd_acbs_immune = post_ddd_acbs_immune if period ==1
	
gen ddd_acbs_rheum = .
replace ddd_acbs_rheum = pre_ddd_acbs_rheum if period ==0
replace ddd_acbs_rheum = post_ddd_acbs_rheum if period ==1
	
gen ddd_acbs_uro = .
replace ddd_acbs_uro = pre_ddd_acbs_uro if period ==0
replace ddd_acbs_uro = post_ddd_acbs_uro if period ==1
	
gen ddd_acbs_resp = .
replace ddd_acbs_resp = pre_ddd_acbs_resp if period ==0
replace ddd_acbs_resp = post_ddd_acbs_resp if period ==1


*Create margins tables

*ACBS MARGINS

local outcomes ddd_acbs ddd_acbs_cardio ddd_acbs_neuro ddd_acbs_uro ddd_acbs_gi ddd_acbs_resp ddd_acbs_immune ddd_acbs_rheum ddd_acbs_endo

putdocx clear
putdocx begin, pagesize(A4) font("Arial", 10)

local first 1

foreach outcome of local outcomes {

    mixed `outcome' i.case##i.period##i.efi2cat ///
        age i.gender i.pat_imd5 i.ethn i.datatype ///
        || patid:, vce(cluster matchedcase)

    *Marginal means
    margins case#period#efi2cat, post
    matrix M = r(table)
	
	testparm i.case#i.period#i.efi2cat

    *Difference-in-differences
    contrast case#period@efi2cat, post
    matrix C = r(table)

    if `first' == 0 {
        putdocx pagebreak
    }

    local first 0

    putdocx paragraph, style(Heading1)
    putdocx text ("`outcome'")

    putdocx table tbl = (5,6), border(all, single)

    putdocx table tbl(1,1) = ("Frailty")
    putdocx table tbl(1,2) = ("Controls: Pre")
    putdocx table tbl(1,3) = ("Controls: Post")
    putdocx table tbl(1,4) = ("Cases: Pre")
    putdocx table tbl(1,5) = ("Cases: Post")
    putdocx table tbl(1,6) = ("DiD (95% CI)")

    forvalues c = 1/6 {
        putdocx table tbl(1,`c'), bold
    }

    forvalues f = 1/4 {

        local r = `f' + 1

        *Margins columns
        local c1 = `f'
        local c2 = `f' + 4
        local c3 = `f' + 8
        local c4 = `f' + 12

        *Controls - pre
        local b = M[1,`c1']
        local l = M[5,`c1']
        local u = M[6,`c1']

        local b1 : display %6.2f `b'
        local l1 : display %6.2f `l'
        local u1 : display %6.2f `u'

        *Controls - post
        local b = M[1,`c2']
        local l = M[5,`c2']
        local u = M[6,`c2']

        local b2 : display %6.2f `b'
        local l2 : display %6.2f `l'
        local u2 : display %6.2f `u'

        *Cases - pre
        local b = M[1,`c3']
        local l = M[5,`c3']
        local u = M[6,`c3']

        local b3 : display %6.2f `b'
        local l3 : display %6.2f `l'
        local u3 : display %6.2f `u'

        *Cases - post
        local b = M[1,`c4']
        local l = M[5,`c4']
        local u = M[6,`c4']

        local b4 : display %6.2f `b'
        local l4 : display %6.2f `l'
        local u4 : display %6.2f `u'

        *DiD
        local b = C[1,`f']
        local l = C[5,`f']
        local u = C[6,`f']

        local bd : display %6.2f `b'
        local ld : display %6.2f `l'
        local ud : display %6.2f `u'

        *Frailty label
        if `f' == 1 local frailty Robust
        if `f' == 2 local frailty Mild
        if `f' == 3 local frailty Moderate
        if `f' == 4 local frailty Severe

        putdocx table tbl(`r',1) = ("`frailty'")

        putdocx table tbl(`r',2) = ///
            ("`b1' (`l1' to `u1')")

        putdocx table tbl(`r',3) = ///
            ("`b2' (`l2' to `u2')")

        putdocx table tbl(`r',4) = ///
            ("`b3' (`l3' to `u3')")

        putdocx table tbl(`r',5) = ///
            ("`b4' (`l4' to `u4')")

        putdocx table tbl(`r',6) = ///
            ("`bd' (`ld' to `ud')")
    }

    putdocx paragraph
    putdocx text ///
        ("Adjusted marginal means (95% CI). DiD = difference-in-differences, calculated as the change from pre- to post-index among cases minus the corresponding change among controls.")
}

putdocx save ///
    "PATH:\\Descriptives Paper/ACBS_margins_all_outcomes_ethn_smallercohort-tg2.docx", ///
    replace
	
	
	
	
	
	
*ACBS MARGINS 3 DRUGS-------------------------------------------------------------------------------------------------------------------------------------------------------------------------

*LOAD FULL DESCRIPTIVES DATASET
use "PATH:\\Descriptives Paper\descriptives-full.dta", clear
drop _merge

*SELECT REDUCED CONTROL SAMPLE
merge m:1 patid using "PATH:\\firstgencont.dta"
drop _merge

merge m:1 patid using "PATH:\\firstgencase.dta"
drop _merge

gen firstgen = 0
replace firstgen = 1 if firstgencont==1
replace firstgen = 1 if firstgencase==1

drop if firstgen!=1

replace matchedcase = patid if missing(matchedcase)

keep if tagunique==1

*CONT ANALYSIS
gen ethn = .
replace ethn = 1 if ethnicity=="Bangladesi" | ethnicity=="Pakistani" | ethnicity=="Indian"
replace ethn = 2 if ethnicity=="Chinese" | ethnicity=="Oth_Asian" 
replace ethn = 3 if ethnicity=="Bl_Afric" | ethnicity=="Bl_Other" | ethnicity=="Bl_Carib"
replace ethn = 4 if ethnicity=="White"
replace ethn = 5 if ethnicity=="Mixed" | ethnicity=="Other"
replace ethn = 6 if ethn==.
label define ethn 1 "South Asian" 2 "Chinese or Other Asian" 3 "Black" 4 "White" 5 "Mixed or Other" 6 "Unknown"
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

*generate main dataset
expand 2
drop period
bysort patid: gen period = _n - 1
gen ddd_acbs3 = .
replace ddd_acbs3 = pre_ddd_acbs3 if period ==0
replace ddd_acbs3 = post_ddd_acbs3 if period ==1
label define periodlbl 0 "Pre-dementia" 1 "Post-dementia"
label values period periodlbl
tab period

*Generate margins
gen ddd_acbs_neuro3 = .
replace ddd_acbs_neuro3 = pre_ddd_acbs_neuro3 if period ==0
replace ddd_acbs_neuro3 = post_ddd_acbs_neuro3 if period ==1

gen ddd_acbs_cardio3 = .
replace ddd_acbs_cardio3 = pre_ddd_acbs_cardio3 if period ==0
replace ddd_acbs_cardio3 = post_ddd_acbs_cardio3 if period ==1
	
gen ddd_acbs_gi3 = .
replace ddd_acbs_gi3 = pre_ddd_acbs_gi3 if period ==0
replace ddd_acbs_gi3 = post_ddd_acbs_gi3 if period ==1
	
gen ddd_acbs_immune3 = .
replace ddd_acbs_immune3 = pre_ddd_acbs_immune3 if period ==0
replace ddd_acbs_immune3 = post_ddd_acbs_immune3 if period ==1
	
gen ddd_acbs_rheum3 = .
replace ddd_acbs_rheum3 = pre_ddd_acbs_rheum3 if period ==0
replace ddd_acbs_rheum3 = post_ddd_acbs_rheum3 if period ==1
	
gen ddd_acbs_uro3 = .
replace ddd_acbs_uro3 = pre_ddd_acbs_uro3 if period ==0
replace ddd_acbs_uro3 = post_ddd_acbs_uro3 if period ==1
	
gen ddd_acbs_resp3 = .
replace ddd_acbs_resp3 = pre_ddd_acbs_resp3 if period ==0
replace ddd_acbs_resp3 = post_ddd_acbs_resp3 if period ==1

*ACBS MARGINS

local outcomes ddd_acbs3 ddd_acbs_cardio3 ddd_acbs_neuro3 ddd_acbs_uro3 ddd_acbs_gi3 ddd_acbs_immune3 

putdocx clear
putdocx begin, pagesize(A4) font("Arial", 10)

local first 1

foreach outcome of local outcomes {

    mixed `outcome' i.case##i.period##i.efi2cat ///
        age i.gender i.pat_imd5 i.ethn i.datatype ///
        || patid:, vce(cluster matchedcase)

    *Marginal means
    margins case#period#efi2cat, post
    matrix M = r(table)
	
	testparm i.case#i.period#i.efi2cat

    *Difference-in-differences
    contrast case#period@efi2cat, post
    matrix C = r(table)

    if `first' == 0 {
        putdocx pagebreak
    }

    local first 0

    putdocx paragraph, style(Heading1)
    putdocx text ("`outcome'")

    putdocx table tbl = (5,6), border(all, single)

    putdocx table tbl(1,1) = ("Frailty")
    putdocx table tbl(1,2) = ("Controls: Pre")
    putdocx table tbl(1,3) = ("Controls: Post")
    putdocx table tbl(1,4) = ("Cases: Pre")
    putdocx table tbl(1,5) = ("Cases: Post")
    putdocx table tbl(1,6) = ("DiD (95% CI)")

    forvalues c = 1/6 {
        putdocx table tbl(1,`c'), bold
    }

    forvalues f = 1/4 {

        local r = `f' + 1

        *Margins columns
        local c1 = `f'
        local c2 = `f' + 4
        local c3 = `f' + 8
        local c4 = `f' + 12

        *Controls - pre
        local b = M[1,`c1']
        local l = M[5,`c1']
        local u = M[6,`c1']

        local b1 : display %6.2f `b'
        local l1 : display %6.2f `l'
        local u1 : display %6.2f `u'

        *Controls - post
        local b = M[1,`c2']
        local l = M[5,`c2']
        local u = M[6,`c2']

        local b2 : display %6.2f `b'
        local l2 : display %6.2f `l'
        local u2 : display %6.2f `u'

        *Cases - pre
        local b = M[1,`c3']
        local l = M[5,`c3']
        local u = M[6,`c3']

        local b3 : display %6.2f `b'
        local l3 : display %6.2f `l'
        local u3 : display %6.2f `u'

        *Cases - post
        local b = M[1,`c4']
        local l = M[5,`c4']
        local u = M[6,`c4']

        local b4 : display %6.2f `b'
        local l4 : display %6.2f `l'
        local u4 : display %6.2f `u'

        *DiD
        local b = C[1,`f']
        local l = C[5,`f']
        local u = C[6,`f']

        local bd : display %6.2f `b'
        local ld : display %6.2f `l'
        local ud : display %6.2f `u'

        *Frailty label
        if `f' == 1 local frailty Robust
        if `f' == 2 local frailty Mild
        if `f' == 3 local frailty Moderate
        if `f' == 4 local frailty Severe

        putdocx table tbl(`r',1) = ("`frailty'")

        putdocx table tbl(`r',2) = ///
            ("`b1' (`l1' to `u1')")

        putdocx table tbl(`r',3) = ///
            ("`b2' (`l2' to `u2')")

        putdocx table tbl(`r',4) = ///
            ("`b3' (`l3' to `u3')")

        putdocx table tbl(`r',5) = ///
            ("`b4' (`l4' to `u4')")

        putdocx table tbl(`r',6) = ///
            ("`bd' (`ld' to `ud')")
    }

    putdocx paragraph
    putdocx text ///
        ("Adjusted marginal means (95% CI). DiD = difference-in-differences for 3 drugs, calculated as the change from pre- to post-index among cases minus the corresponding change among controls.")
}

putdocx save ///
    "PATH:\\Descriptives Paper/ACBS_margins_all_outcomes_ethn_smallercohort_3drugs.docx", ///
    replace

************************************************* EXPANDED SAMPLE: POISSON GLM MARGINS FOR ALL ACBS DRUG CATEGORIES***************************************************************************

use "PATH:\descriptives-complete-meds-for-analysis_controlsandcases", clear

* Keep only valid cases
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
keep if case == 0 | control_exists == 1

*Gen followup

gen post_followup_start = demcert_index + 90
gen post_followup_end = validend
gen post_followup_days = post_followup_end - post_followup_start + 1
replace post_followup_days = . if post_followup_days <= 0

gen pre_followup_start = demcert_index - 90
gen pre_followup_end = validstart
gen pre_followup_days = pre_followup_start - pre_followup_end + 1
replace pre_followup_days = . if pre_followup_days <= 0

*Outcomes
local outcomes ddd_acbs ddd_acbs_cardio ddd_acbs_neuro ddd_acbs_uro ///
    ddd_acbs_gi ddd_acbs_resp ddd_acbs_immune ddd_acbs_rheum ddd_acbs_endo

local stubs

foreach outcome of local outcomes {

    rename pre_`outcome' `outcome'_pre
    rename post_`outcome' `outcome'_post

    local stubs `stubs' `outcome'_
}

rename pre_followup_days followup_days_pre
rename post_followup_days followup_days_post

drop period

reshape long `stubs' followup_days_, i(patid) j(period) string

*Period for reshape
gen byte period_num = .
replace period_num = 0 if period == "pre"
replace period_num = 1 if period == "post"

label define period_lbl 0 "Pre-dementia" 1 "Post-dementia"
label values period_num period_lbl

gen log_followup_days = ln(followup_days_) if followup_days_ > 0

*Make sure covariables accurate
gen ethn = .

replace ethn = 1 if ethnicity=="Bangladesi" | ethnicity=="Pakistani" | ethnicity=="Indian"
replace ethn = 2 if ethnicity=="Chinese" | ethnicity=="Oth_Asian"
replace ethn = 3 if ethnicity=="Bl_Afric" | ethnicity=="Bl_Other" | ethnicity=="Bl_Carib"
replace ethn = 4 if ethnicity=="White"
replace ethn = 5 if ethnicity=="Mixed" | ethnicity=="Other"

label define ethn 1 "South Asian" 2 "Chinese or Other Asian" ///
    3 "Black" 4 "White" 5 "Mixed or Other"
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

*Doc
putdocx clear
putdocx begin, pagesize(A4) font("Arial", 10)

local first 1

*Loop for GLM
foreach outcome of local outcomes {

    glm `outcome'_ i.case##i.period_num##i.efi2cat ///
        c.age i.gender i.pat_imd5 i.ethn i.datatype, ///
        family(poisson) link(log) ///
        offset(log_followup_days) ///
        vce(cluster matchedcase)

	*p value
    testparm i.case#i.period_num#i.efi2cat
	*annualised marginal means
    margins case#period_num#efi2cat, ///
        expression(predict(mu)/exp(log_followup_days)*365) post

    matrix M = r(table)

	*DiDs per frailty category
    matrix C = J(6,4,.)

    forvalues f = 0/3 {

        local col = `f' + 1

        lincom ///
            (_b[1.case#1.period_num#`f'.efi2cat] - ///
             _b[1.case#0.period_num#`f'.efi2cat]) - ///
            (_b[0.case#1.period_num#`f'.efi2cat] - ///
             _b[0.case#0.period_num#`f'.efi2cat])

        matrix C[1,`col'] = r(estimate)
        matrix C[5,`col'] = r(lb)
        matrix C[6,`col'] = r(ub)
    }

	*Gen table
    if `first' == 0 {
        putdocx pagebreak
    }

    local first 0

    putdocx paragraph, style(Heading1)
    putdocx text ("`outcome'")

    putdocx table tbl = (5,6), border(all, single)

    putdocx table tbl(1,1) = ("Frailty")
    putdocx table tbl(1,2) = ("Controls: Pre")
    putdocx table tbl(1,3) = ("Controls: Post")
    putdocx table tbl(1,4) = ("Cases: Pre")
    putdocx table tbl(1,5) = ("Cases: Post")
    putdocx table tbl(1,6) = ("DiD (95% CI)")

    forvalues c = 1/6 {
        putdocx table tbl(1,`c'), bold
    }

    forvalues f = 1/4 {

        local r = `f' + 1

        * Margins columns
        local c1 = `f'
        local c2 = `f' + 4
        local c3 = `f' + 8
        local c4 = `f' + 12


        * CONTROLS - PRE
        local b = M[1,`c1']
        local l = M[5,`c1']
        local u = M[6,`c1']

        local b1 : display %6.2f `b'
        local l1 : display %6.2f `l'
        local u1 : display %6.2f `u'


        * CONTROLS - POST
        local b = M[1,`c2']
        local l = M[5,`c2']
        local u = M[6,`c2']

        local b2 : display %6.2f `b'
        local l2 : display %6.2f `l'
        local u2 : display %6.2f `u'


        * CASES - PRE
        local b = M[1,`c3']
        local l = M[5,`c3']
        local u = M[6,`c3']

        local b3 : display %6.2f `b'
        local l3 : display %6.2f `l'
        local u3 : display %6.2f `u'


        * CASES - POST
        local b = M[1,`c4']
        local l = M[5,`c4']
        local u = M[6,`c4']

        local b4 : display %6.2f `b'
        local l4 : display %6.2f `l'
        local u4 : display %6.2f `u'


        * DIFFERENCE-IN-DIFFERENCES
        local b = C[1,`f']
        local l = C[5,`f']
        local u = C[6,`f']

        local bd : display %6.2f `b'
        local ld : display %6.2f `l'
        local ud : display %6.2f `u'


        * FRAILTY LABELS
        if `f' == 1 local frailty Robust
        if `f' == 2 local frailty Mild
        if `f' == 3 local frailty Moderate
        if `f' == 4 local frailty Severe


        * WRITE TABLE CELLS
        putdocx table tbl(`r',1) = ("`frailty'")

        putdocx table tbl(`r',2) = ///
            ("`b1' (`l1' to `u1')")

        putdocx table tbl(`r',3) = ///
            ("`b2' (`l2' to `u2')")

        putdocx table tbl(`r',4) = ///
            ("`b3' (`l3' to `u3')")

        putdocx table tbl(`r',5) = ///
            ("`b4' (`l4' to `u4')")

        putdocx table tbl(`r',6) = ///
            ("`bd' (`ld' to `ud')")
    }

	*Footnote
    putdocx paragraph

    putdocx text ///
        ("Adjusted marginal rates per 365 days (95% CI). DiD = difference-in-differences, calculated as the change from pre- to post-index among cases minus the corresponding change among controls.")

}

*Save doc
putdocx save ///
    "PATH:\\Descriptives Paper/ACBS_margins_all_outcomes_GLM_expanded.docx", ///
    replace

	*******FIN********