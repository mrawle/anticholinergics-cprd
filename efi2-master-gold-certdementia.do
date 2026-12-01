*CALCULATING EFI2 GOLD (SEE SEPERATE PYTHON CODE FOR HOW TO LOOP THROUGH MASTER CPRD DATA FILES AND EXTRACT RELEVANT EFI CODES TO SINGLE FILES FOR EACH DEFICIT)
clear

set trace on

local i = 0
local myfilelist : dir "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/deficit_csvs/gold" files "*.txt"

use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold_demdates.dta"
tempfile indexdates
save `indexdates'

*LOOP THROUGH STANDARD DEFICIT FILES TO GENERATE EARLIEST DATE OF EACH DEFICIT (IE SCORE IS POSTIVE AFTER THIS DATE)
foreach f of local myfilelist {
	import delimited "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/deficit_csvs/gold/`f'", stringcols(1 2) clear
	
	*THIS CODES EXCEPTIONS, INITIALLY BY DEFINING AN IDENTIFIER FOR THE SPECIFIC DEFICT STUDIED, DRAWN FROM THE FILENAME RATHER THAN THE FILE CONTENTS (ALSO DROP CHARACTERS THAT WILL BREAK LOOP)
	local defname = lower("`f'")
	local defname = subinstr("`defname'", "_gold", "", .)
	local defname = subinstr("`defname'", "&", "", .)
	local defname = subinstr("`defname'", "(", "", .)
	local defname = subinstr("`defname'", ")", "", .)
	local defname = subinstr("`defname'", "_", "", .)
	local defname = subinstr("`defname'", ".txt", "", .)
	
	di "`defname' generated, working on this file"
	
	*MERGE WITH THE APPROPRIATE REFERENCE FILE FOR SPEED, FILES ARE IDENTICAL BUT ABRIDGED DOES NOT HAVE THE LONG STRING VARIABLE CODEDESCRIPTION, AND ABRIDGED-ABRIDGED DOES NOT HAVE THE LONG STRING OTHERINSTRUCTION
	if inlist("`defname'", "activitylimitation", "alcohol", "cognitiveimpairment", "copd", "falls", "peripheralvasculardisease", "skinulcer", "weightloss"){
	merge m:1 medcode deficit using "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\shared-files-olivia-andy-clegg\eFI2_MedCodes_gold-working-abridged.dta"
	}
	else if inlist("`defname'", "hypotensionsyncope", "bodymassindex"){
		merge m:1 medcode deficit using "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\shared-files-olivia-andy-clegg\eFI2_MedCodes_gold-working.dta"
	}
	else {
		merge m:1 medcode deficit using "S:\CALIBER_21_000660\2025 Analyses\Descriptives Paper\shared-files-olivia-andy-clegg\eFI2_MedCodes_gold-working-abridged-abridged.dta"
	}
	drop _merge
	drop if patid == ""
	
	*GENERATE AN INDEX DATE WHICH IS WHEN THE EFI IS CALCULATED AT
	*FOR THIS FILE, IT IS USING A NUMBER OF YEARS
	joinby patid using `indexdates'
	drop if missing(deficit)
	*INPUT THE NUMBER OF YEARS TO CALCULATE THE EFI (PRIOR TO DEMENTIA DIAGNOSIS)
	gen lookupyears = 1
	*THEN CREATE THE INDEX DATE (IN THIS EXAMPLE, FOUR YEARS BEFORE INCIDENT DEMENTIA)
	drop if demcert_index == .
	gen indexdate = demcert_index - (365.25 * lookupyears)
	format indexdate %td
	
	*THIS WILL SKIP ANY NOW MISSING DEFICITS TO AVOID THE LOOP BREAKING
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*DROP DUPLICATES
	duplicates report
	duplicates drop
	
	*AGAIN, ENSURE MISSING DATA DOESN'T BREAK THE LOOP
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}
	
	*FORMAT EVENTDATE CORRECTLY & DROP EVENTS AFTER THE INDEXDATE
	gen eventdate2 = date(eventdate, "DMY")
	format eventdate2 %td
	drop eventdate
	rename eventdate2 eventdate
	drop if eventdate > indexdate
	
	*IF THERE IS AN AGE LIMIT, DROP EVENTS WHICH ARE BEFORE THE AGELIMIT
	count if !missing(agelimit)
	
	if r(N) > 0 {
			merge m:1 patid using "S:\CALIBER_21_000660\Working_Datasets\GOLD 2022\patid_Extract_Patient_001\master_gender_yob.dta"
			drop _merge
			drop if deficit==""
			gen eventyear = year(eventdate)
			gen age_at_event= eventyear - yob
			drop if !missing(agelimit) & age_at_event < agelimit
	}
	
	*IF THERE IS A TIME CONSTRAINT, DROP EVENTS WHICH ARE OUTSIDE THE TIME CONSTRAINT (USING INDEXDATE)
	count if !missing(timeconstraint)
	
	if r(N) > 0 {
		drop if !missing(timeconstraint) & eventdate < (indexdate - [365.25 * timeconstraint])
	}
	
	*------------------------------------------------------EXCEPTIONS------------------------------------------------------------*
	*HYPOTENSION NEEDS TO CALCULATE FOR VALUES
	if "`defname'" == "hypotensionsyncope" {
		recode data_1 (0=.) if otherinstruction!="If greater than 0"
		recode data_2 (0=.) if otherinstruction!="If greater than 0"
		*SEPARATE DIASTOLIC AND SYSTOLIC READINGS AND DROP MISSING VALUES, PLUS VALUES OUTSIDE TARGET THRESHOLDS
		gen systolic=.
		gen diastolic=.
		*REPLACE BIOLOGICALLY IMPLAUSIBLE BP VALUES
		replace data_1 = (data_1 * 10) if data_1 <=10 & otherinstruction!=""
		replace data_2 = (data_2 * 10) if data_2 <=10 & otherinstruction!=""
		*DROP DIASTOLIC RECORDS WITHOUT A LOW BP
		drop if otherinstruction=="3 readings less than 60 EVER" & data_1>=60 & data_2>=60
		drop if otherinstruction=="3 readings less than 60 EVER" & data_1>=60 & data_2==.
		drop if otherinstruction=="3 readings less than 60 EVER" & data_1==.
		*DROP SYSTOLIC RECORDS WITHOUT A LOW BP
		drop if otherinstruction=="3 readings less than 90 EVER" & data_1>=90 & data_2>=90
		drop if otherinstruction=="3 readings less than 90 EVER" & data_1>=90 & data_2==.
		drop if otherinstruction=="3 readings less than 90 EVER" & data_1==.
		*GENERATE SYSTOLIC AND DIASTOLIC VARIABLES
		gen systval = .
		replace systval = data_1 if otherinstruction=="3 readings less than 90 EVER"
		replace systval = data_2 if systval>=90 & systval!=. & otherinstruction=="3 readings less than 90 EVER"
		gen diastval = .
		replace diastval = data_1 if otherinstruction=="3 readings less than 60 EVER"
		replace diastval = data_1 if diastval>=60 & diastval!=. & otherinstruction=="3 readings less than 60 EVER"
		*DROP MISSING GENERAL BP READINGS
		drop if data_1==. & otherinstruction == "3 readings less than 90 systolic or 60 diastolic EVER"
		*WHERE THERE ARE TWO BP READINGS RECORDED AS 'BP' TAKEN ON THE SAME DAY WITHOUT DEFINING SYSTOLIC VS DIASTOLIC, ASSUME SYSTOLIC IS THE HIGHER OF THE TWO READINGS, AND DIASTOLIC THE LOWER. REPLACE BIOLOGICALLY IMPLAUSIBLE BP VALUES.
		replace systval = max(data_1, data_2) if otherinstruction=="3 readings less than 90 systolic or 60 diastolic EVER" & !missing(data_1, data_2)
		replace diastval = min(data_1, data_2) if otherinstruction=="3 readings less than 90 systolic or 60 diastolic EVER" & !missing(data_1, data_2)
		*NOW DROP THE SYSTOLIC VALUES ABOVE 90, AND THE DIASTOLIC VALUES ABOVE 60
		drop if systval >= 90 & diastval >=60 & otherinstruction!="" & otherinstruction!="If greater than 0"
		*GENERATE A SYSTOLIC IF THERE IS A LOW BP, AND DIASTOLIC IF THERE IS A LOW BP
		replace systolic=1 if systval < 90 & otherinstruction!="" & otherinstruction!="If greater than 0"
		replace diastolic=1 if diastval < 60 & otherinstruction!="" & otherinstruction!="If greater than 0"
		*COLLAPSE TO KEEP ONLY THE LATEST DATE OF AT LEAST 3 SYSTOLIC BP READINGS <90, IF FEWER READINGS THAN THIS, DROP THE OBSERVATIONS
		*NOTE CAUTION WHERE THERE IS A SPLIT BP READING, AS YOU NEED TO RETAIN THE DIASTOLIC EVEN IF YOU ARE DROPPING THE SYSTOLIC (AND VICE VERSA). THESE ARE CODED AS REMNANTS, SO HELD ONTO FOR THE NEXT ANALYSIS, BUT DROPPED FOLLOWING THIS.
		bysort patid demcert_index: egen nsys = total(systolic == 1)
		bysort patid demcert_index (eventdate): gen keep_latest = _n == _N if nsys >= 3
		drop if nsys >= 3 & keep_latest != 1
		drop if nsys < 3 & systolic == 1 & missing(diastolic)
		gen remnant = .
		replace remnant = 1 if nsys < 3 & systolic == 1
		drop nsys keep_latest
		*COLLAPSE TO KEEP ONLY THE LATEST DATE OF AT LEAST 3 DIASTOLIC BP READINGS <60, IF FEWER READINGS THAN THIS, DROP THE OBSERVATIONS
		bysort patid demcert_index: egen nsys = total(diastolic == 1)
		bysort patid demcert_index (eventdate): gen keep_latest = _n == _N if nsys >= 3
		drop if nsys >= 3 & keep_latest != 1
		drop if nsys < 3 & diastolic == 1 & missing(systolic)
		replace remnant = 1 if nsys < 3 & diastolic == 1
		drop nsys keep_latest
		*DROP THE REMNANTS, WHERE A DUAL BP WAS RETAINED BUT STILL DIDN'T MEET THE CRITERIA FOR HYPOTENSION/SYNCOPE.
		drop if remnant == 1
		drop if data_1==. & otherinstruction=="3 readings less than 90 systolic or 60 diastolic EVER" 
		*CLEAN UP BPS THAT ARE TOO HIGH
		drop if systval >= 90 & data_1==. & diastval==. & systval!=.
		drop if systval >= 90 & data_1==. & diastval >= 60 & systval!=.
		drop if systval >= 90 & data_1 >= 90 & diastval >= 60 & systval!=.
		drop if systval >= 90 & data_1 >= 90 & diastval==. & systval!=.
		drop if diastval >= 60 & data_1==. & systval==. & diastval!=.
		drop if diastval >= 60 & data_1 >= 90 & systval==. & diastval!=.
		drop if diastval >= 60 & data_1==. & systval >= 90 & diastval!=.
		drop if diastval >= 60 & data_1 >= 90 & systval >= 90 & diastval!=.
		drop if data_1 >= 60 & diastval > 60 & diastval!=. & systval >= 90
		*FINAL TIDY FOR FALLS VARIABLE THAT MAY BE IN DATASET
		drop if otherinstruction=="If greater than 0" & data_1 <= 0
		drop if otherinstruction=="If greater than 0" & data_1 == .
	}
	
	*BMI NEEDS TO ALSO ACCOUNT FOR MISSING DATA, AND NUMERICAL AND TEXT VALUES THAT CORRESPOND TO BEING UNDERWEIGHT VS NORMAL WEIGHT/HIGHER
	if "`defname'" == "bodymassindex" {
		gen underweight=.
		replace underweight=1 if otherinstruction=="BMI 30+ = obesity, BMI <18.5 Underweight" & data_1 < 18.5 & data_1!=. | codedescription=="BODY MASS INDEX LESS THAN 16.5" | codedescription=="BODY MASS INDEX" & data_1 < 18.5 & data_1!=.
		replace underweight=0 if  codedescription=="BMI 40+ - SEVERELY OBESE" | codedescription=="BODY MASS INDEX 30+ - OBESITY" | codedescription=="BODY MASS INDEX LESS THAN 20" | codedescription=="OBESE CLASS I" | codedescription=="OBESE CLASS II" | codedescription=="OBESE CLASS II (BMI 35.0-39.9)" | codedescription=="OBESE CLASS III" | codedescription=="OBESE CLS III (BMI EQ/GR 40.0)" | codedescription=="OBESE CLASS I (BODY MASS INDEX 30.0 - 34.9)" | otherinstruction=="BMI 30+ = obesity, BMI <18.5 Underweight" & data_1 >= 18.5 & data_1!=. | codedescription=="BODY MASS INDEX" & data_1 >= 18.5 & data_1!=.
		replace eventdate=. if underweight==.
	}
	
	*ACTIVITY LIMITATION HAS THE BARTHEL INDEX TO CODE
	if "`defname'" == "activitylimitation" {
		replace eventdate=. if otherinstruction=="Equal to or less than 18" & data_1 > 18
		replace eventdate=. if otherinstruction=="Equal to or less than 18" & data_1==.
	}
	
	*COGNITIVE IMPAIRMENT HAS THE GP COG
	if "`defname'" == "cognitiveimpairment" {
		replace eventdate=. if otherinstruction=="If equal to or greater than 8" & data_1 < 8
		replace eventdate=. if otherinstruction=="If equal to or greater than 8" & data_1 == .
	}
	
	*FALLS HAS A NUMBER OF FALLS VARIABLE
	if "`defname'" == "falls" {
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 <= 0
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 == .
	}
	
	*PERIPHERAL VASCULAR DISEASE HAS THE ABPI
	if "`defname'" == "peripheralvasculardisease" {
		replace eventdate=. if otherinstruction=="If less than 0.95" & data_1 >= 0.95
		replace eventdate=. if otherinstruction=="If less than 0.95" & data_1 == .
	}
	
	*SKIN ULCER HAS A NUMERICAL GRADING
	if "`defname'" == "skinulcer" {
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 <= 0
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 == .
		replace eventdate=. if otherinstruction=="Any value" & data_1 ==.
	}
	
	*WEIGHT LOSS HAS A MUST SCORE
	if "`defname'" == "weightloss" {
		replace eventdate=. if otherinstruction=="If equal to or greater than 1" & data_1 < 1
		replace eventdate=. if otherinstruction=="If equal to or greater than 1" & data_1 == .
	}
	
	*COPD HAS A NUMBER OF EXACERBATIONS
	if "`defname'" == "copd" {
		destring data_1, replace
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 <= 0
		replace eventdate=. if otherinstruction=="If greater than 0" & data_1 == .
		replace eventdate=. if otherinstruction=="Code if >0" & data_1 <= 0
		replace eventdate=. if otherinstruction=="Code if >0" & data_1 == .
	}
	
	*ALCOHOL IS COMPLEX, WE NEED TO SEPERATELY ACCOUNT FOR WHERE UNITS ARE RECORDED AS PER WEEK, OR PER DAY. WE NEED TO IDENTIFY HARMFUL DRINKING, PRIOR HARMFUL DRINKING, NORMAL DRINKING, AND HIGH RISK DRINKING (AS MISSING IS IMPORTANT LATER)
	if "`defname'" == "alcohol" {
		
		gen harmful_drinker = 0
		replace harmful_drinker = 1 if otherinstruction=="Harmful drinking"
		replace harmful_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking)" & data_1 >= 49 & data_1!=.
		replace harmful_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking). Multiply by 7 to get weekly units." & data_1*7 >= 49 & data_1!=.
		
		gen highrisk_drinker = 0
		replace highrisk_drinker = 1 if otherinstruction=="Higher risk drinking"
		replace highrisk_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking)" & data_1 >= 21 & data_1!=.
		replace highrisk_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking). Multiply by 7 to get weekly units." & data_1*7 >= 21 & data_1!=.
		replace highrisk_drinker = 0 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking)" & data_1 >= 49 & data_1!=.
		replace highrisk_drinker = 0 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking). Multiply by 7 to get weekly units." & data_1*7 >= 49 & data_1!=.
		
		gen prior_drinker = 0
		replace prior_drinker = 1 if otherinstruction=="Previous higher risk/harmful drinking"
		
		gen normal_drinker = 0
		replace normal_drinker = 1 if otherinstruction=="Zero alcohol"
		replace normal_drinker = 1 if otherinstruction=="Lower risk drinking"
		replace normal_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking)" & data_1 <= 20 & data_1!=.
		replace normal_drinker = 1 if otherinstruction=="Alcohol - numeric (0 = code as zero alcohol; 1-20 = code as lower risk drinking; 21-48 = code as higher risk drinking; 49+ = code as harmful drinking). Multiply by 7 to get weekly units." & data_1*7 <= 20 & data_1!=.
		
		gen drink_cat = 0
		replace drink_cat = 1 if normal_drinker==1
		replace drink_cat = 2 if prior_drinker==1
		replace drink_cat = 3 if highrisk_drinker==1
		replace drink_cat = 4 if harmful_drinker==1
	}

	*IF THEY ARE A SMOKER / BMI / ALCOHOL, INSTEAD LOOK AT THE EVENTDATE CLOSEST TO THE INDEXDATE (AS THE MOST CURRENT IS WHAT SHOULD BE COUNTED)
	if inlist("`defname'", "smokercurrent", "smokerex", "bodymassindex", "alcohol") {
		drop if eventdate > indexdate
		if "`defname'" == "bodymassindex" {
			collapse (max) eventdate, by(patid demcert_index underweight)
		}
		else if "`defname'" == "alcohol" {
			collapse (max) eventdate, by(patid demcert_index drink_cat)
		}
		else {
			collapse (max) eventdate, by(patid demcert_index)
		}
	}
	else {
		drop if eventdate > indexdate
		collapse (min) eventdate, by(patid demcert_index)
	}
	
	*KEEP ONLY THE RELEVANT VARIABLES TO MOVE INTO THE MASTER DEFICIT FILE
	*SPECIAL CODING FOR BODY MASS INDEX, WHERE ONLY LATEST  EVENT IS USED
	*SPECIAL CODING FOR DRINKING, WHERE EACH EXPOSURE CATEGORY (MOST RECENT INCIDENT) RECORDED
	if inlist("`defname'", "bodymassindex", "alcohol") {
		if "`defname'" == "bodymassindex"{
			preserve
			drop if underweight==1
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_normal
			merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
			save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
			restore
			drop if underweight==0
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_uw
			merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
			save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
		}
		else if "`defname'" == "alcohol"{
			preserve
			keep if drink_cat==1
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_normal_drinker
			merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
			save "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/deficit_csvs/gold/final-files/dementia_patids.dta", replace
			restore
			
			preserve
			keep if drink_cat==3
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_highrisk_drinker
			merge 1:1 patid demcert_index using "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/deficit_csvs/gold/final-files/dementia_patids.dta", nogen
			save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
			restore
			
			preserve
			keep if drink_cat==2
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_prior_drinker
			merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
			save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
			restore
			
			keep if drink_cat==4
			keep patid demcert_index eventdate
			rename eventdate deficit_`defname'_harmful_drinker
			merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
			save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
		}
	}
	else {
		keep patid demcert_index eventdate
		rename eventdate deficit_`defname'
		merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", nogen
		save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", replace
	}
}

*SAVE THE MASTER FILE FOR USE, WHICH WILL CONTAIN VARIABLES FOR EACH DEFICIT, AND THE RELEVANT DATE FOR EACH DEFICIT (OR MISSING) FOR THE EARLIEST (OR LATEST FOR SMOKING, BMI AND ALCOHOL) RELEVANT CODE WITHIN THE VALID PERIOD
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\dementia_patids_gold.dta", clear
save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2-gold-working.dta", replace


*-------------*-------------**************************************-------------*-------------*
*-------------*-------------CREATE WORKABLE FILE TO CALCULATE EFI2-------------*-------------*
*-------------*-------------**************************************-------------*-------------*

use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2-gold-working.dta", clear
drop if missing(demcert_index)
gen indexdate = demcert_index - 365.25*5
format indexdate %td

*ADD A BMI MISSING VARIABLE
gen deficit_bodymass_missing=.
replace deficit_bodymass_missing = indexdate if deficit_bodymassindex_uw==. & deficit_bodymassindex_normal==.
gen deficit_underweight_use = deficit_bodymassindex_uw
replace deficit_underweight_use = . if deficit_bodymassindex_normal > deficit_bodymassindex_uw

*IMPLEMENT HEIRACHY FOR MEMORY CONCERNS, COGNITIVE IMPAIRMENT & DEMENTIA
gen deficit_mem_concerns_use = deficit_memoryconcerns
replace deficit_mem_concerns_use = . if deficit_cognitiveimpairment!=.
replace deficit_mem_concerns_use = . if deficit_dementia!=.
gen deficit_cog_impairment_use = deficit_cognitiveimpairment
replace deficit_cog_impairment_use = . if deficit_dementia!=.

*EDIT ALCOHOL TO CATEGORISE MOST RECENT HIGH EXPOSURE (IE IF HARMFUL DRINKER WITHIN LAST 5 YEARS IS HARMFUL, UNLESS MOST RECENT CODE IS PRIOR DRINKER) ALSO CODE A MISSING ALCOHOL VARIABLE
gen deficit_alcohol_harm_use = deficit_alcohol_harmful_drinker
replace deficit_alcohol_harm_use = . if deficit_alcohol_prior_drinker > deficit_alcohol_harmful_drinker

gen deficit_alcohol_highprior_use = deficit_alcohol_highrisk_drinker
replace deficit_alcohol_highprior_use = deficit_alcohol_prior_drinker if deficit_alcohol_highrisk_drinker==.
replace deficit_alcohol_highprior_use = . if deficit_alcohol_harm_use!=.

gen deficit_alcohol_missing=indexdate
replace deficit_alcohol_missing=. if deficit_alcohol_prior_drinker!=. | deficit_alcohol_harmful_drinker!=. | deficit_alcohol_highrisk_drinker!=. | deficit_alcohol_normal_drinker!=.

*CODE SMOKING CORRECTLY (IF EX SMOKER AFTER CURRENT SMOKER THEN DROP CURRENT SMOKER)
replace deficit_smokercurrent = . if deficit_smokerex > deficit_smokercurrent

*DROP UNNEEDED DEFICITS // DON'T RUN THIS UNTIL YOU'VE CHECKED THE DATA!
drop deficit_memoryconcerns
drop deficit_cognitiveimpairment
rename deficit_mem_concerns_use deficit_memoryconcerns
rename deficit_cog_impairment_use deficit_cognitiveimpairment

drop deficit_bodymassindex_normal
drop deficit_bodymassindex_uw
rename deficit_underweight_use deficit_bmi_low
rename deficit_bodymass_missing deficit_bmi_missing
format deficit_bmi_missing %td

drop deficit_alcohol_harmful_drinker
drop deficit_alcohol_prior_drinker
drop deficit_alcohol_highrisk_drinker
drop deficit_alcohol_normal_drinker
rename deficit_alcohol_harm_use deficit_alcohol_harmful
rename deficit_alcohol_highprior_use deficit_alcohol_highprior
format deficit_alcohol_missing %td

*ADD POLYPHARMACY DEFICIT TO THE FINAL FILE FOR CALCULATION (SEE SEPERATE STATA CODE FOR THE LOOP TO CALCULATE THIS)
*DROP THOSE WITH JUST A POLYPHARMACY COUNT AND NOT AN INDEXDATE
merge 1:1 patid demcert_index using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold\usable_polypharm_counts.dta"
drop if indexdate==.

*GENERATE FINAL EFI2 SCORE
ds deficit_*

*THIS REPLACES ALL EVENTDATES WITH A 1 (IF PRESENT) OR A 0 (IF MISSING)
foreach var of varlist `r(varlist)' {
	local usename = subinstr("`var'", "deficit_", "", .)
	gen `usename' = !missing(`var')
}

drop deficit_*

gen medmanageprobs = 0

*THIS USES FINAL VARIABLES TO CALCULATE OVERALL EFI2
gen efi2 = [0.018 * activitylimitation] + [(0.027 * alcohol_harmful) + (0.162 * alcohol_highprior) + (0.016 * alcohol_missing)] + [0.015 * atrialfibrillation] + [0.029 * cancer] + [(0.013 * cognitiveimpairment) + (0.049 * dementia) + (0.014 * memoryconcerns)] + [0.014 * copd] + [0.006 * dressinggroomingproblems] + [0.014 * environmentproblems] + [0.074 * falls] + [0.009 * fracture] + [0.021 * fragilityfracture] + [0.013 * heartfailure] + [0.039 * housebound] + [0.022 * hypotensionsyncope] + [0.028 * liverproblems] + [0.038 * medmanageprobs] + [0.056 * mobilityproblems] + [0.042 * motorneurondisease] + [(0.030 * bmi_missing) + (0.052 * bmi_low)] + [0.061 * palliativecare] + [0.004 * parkinsonismtremor] + [0.006 * pepticulcerdisease] + [0.003 * pvd] + ([0.038 * polyhigh] + [0.060 * polyxs]) + [0.025 * requirementforcare] + [0.001 * respiratorydisease] + [0.003 * seizures] + [0.001 * selfharm] + [0.026 * skinulcer] + [0.012 * smokercurrent] + [0.028 * socialvulnerability] + [0.013 * stroke] + [0.003 * tia] + [0.023 * weightloss]

*AND CATEGORISES PATIENTS
gen efi2cat = .
replace efi2cat = 3 if efi2 <= 1
replace efi2cat = 2 if efi2 < 0.2392
replace efi2cat = 1 if efi2 < 0.1624
replace efi2cat = 0 if efi2 < 0.0857
*FINALLY LABELING VARIABLE
label variable efi2cat "Electronic Frailty Index (v2)"
label define efilbl 0 "Robust" 1 "Mild frailty" 2 "Moderate frailty" 3 "Severe frailty"
label values efi2cat efilbl

save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2-gold-full.dta", replace

keep patid demcert_index efi2cat
gen datatype="Gold"

save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\efi2_only_gold.dta", replace

