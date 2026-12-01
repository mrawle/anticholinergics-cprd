*LOAD FULL DESCRIPTIVES DATASET
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\2026-descriptives-complete-meds-for-analysis_controlsandcases", clear

*ABRIDGE TO THOSE WITH A YEAR OF DATA
drop if demyear < 2001
drop if demyear >= 2022

label variable age "Age (at dementia diagnosis)"
drop if age < 65

*Drop those without 3 months of medication data prior to dementia diagnosis
drop if demcert_index - 365.25*1 < validstart
tab datatype case

*Drop those without 3 months of medication data post dementia diagnosis
drop if demcert_index + 365.25*1 > validend
tab datatype case

bysort patid: gen byte has_control = 0 if case == 1
bysort matchedcase: egen byte control_exists = max(case == 0)
keep if control_exists==1
tab datatype case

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
*--------------------------------------------------------*

*CREATE A TABLE OF INDIVIDUALS DRUGS BY TIME PERIOD FOR CONTROL AND NOT CONTROL
preserve
drop if period==.
contract drugname period control
reshape wide _freq, i(drugname control) j(period)
rename _freq1 period1
rename _freq2 period2

replace period1 = 0 if missing(period1)
replace period2 = 0 if missing(period2)
gen difference = period2 - period1

reshape wide period1 period2 difference, i(drugname) j(control)
rename period11 control_period1
rename period21 control_period2
rename difference1 control_difference

rename period10 case_period1
rename period20 case_period2
rename difference0 case_difference

foreach var of varlist control_* case_* {
	replace `var' = 0 if missing(`var')
}

sort drugname

gen diffdiff = case_difference - control_difference

gen str20 control_diff = string(control_difference, "%12.0f")
replace control_diff = "+" + string(control_difference, "%12.0f") if control_difference > 0
replace control_diff = "0" if control_difference == 0

gen str20 case_diff = string(case_difference, "%12.0f")
replace case_diff = "+" + string(case_difference, "%12.0f") if case_difference > 0
replace case_diff = "0" if case_difference == 0

gen str20 diff_diff = string(diffdiff, "%12.0f")
replace diff_diff = "+" + string(diffdiff, "%12.0f") if diffdiff > 0
replace diff_diff = "0" if diffdiff == 0

putdocx clear
putdocx begin
putdocx paragraph, style(Title)
putdocx text ("Drug counts pre and post dementia diagnosis")

quietly count
local N = r(N)
local nrows = `N' + 2

putdocx table tbl = (`nrows',8), border(all, single)
putdocx table tbl(1,1) = ("Drug name")
putdocx table tbl(1,2) = ("Controls")
putdocx table tbl(1,3) = ("")
putdocx table tbl(1,4) = ("")
putdocx table tbl(1,5) = ("Cases")
putdocx table tbl(1,6) = ("")
putdocx table tbl(1,7) = ("")
putdocx table tbl(1,8) = ("")
putdocx table tbl(2,1) = ("")
putdocx table tbl(2,2) = ("Pre-dementia")
putdocx table tbl(2,3) = ("Post-dementia")
putdocx table tbl(2,4) = ("Difference")
putdocx table tbl(2,5) = ("Pre-dementia")
putdocx table tbl(2,6) = ("Post-dementia")
putdocx table tbl(2,7) = ("Difference")
putdocx table tbl(2,8) = ("Case-Control Difference")

forvalues i = 1/`N' {
	local row = `i' + 2
	putdocx table tbl(`row',1) = (drugname[`i'])
	putdocx table tbl(`row',2) = (control_period1[`i'])
	putdocx table tbl(`row',3) = (control_period2[`i'])
	putdocx table tbl(`row',4) = (control_diff[`i'])
	putdocx table tbl(`row',5) = (case_period1[`i'])
	putdocx table tbl(`row',6) = (case_period2[`i'])
	putdocx table tbl(`row',7) = (case_diff[`i'])
	putdocx table tbl(`row',8) = (diff_diff[`i'])
}

putdocx save "drug_counts_inc_control.docx", replace

restore

*CREATE A DESCRPTIVES TABLE ONE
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
keep if control==0

dtable age i.gender i.ethn i.pat_imd5 i.dataty i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = 215,437) title(Table 1: Demographics) export(table1.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one.docx, replace

restore


preserve
keep if tagunique==1
keep if control==1

dtable age i.gender i.ethn i.pat_imd5 i.dataty i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = 215,437) title(Table 1: Demographics) export(table1.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one-allcont.docx, replace

restore
preserve
keep if tagunique==1

dtable age i.gender i.ethn i.pat_imd5 i.dataty i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group i.efi2cat, by(control, nototals tests) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = 215,437) title(Table 1: Demographics) export(table1cont.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one-control.docx, replace

restore

*CREATE A TABLE TWO, DRUG COMPOSITIONS
preserve
collapse (max) pre_ddd_acbs_* post_ddd_acbs_* pre_ddd_acbs post_ddd_acbs gender pat_imd5 age efi2cat control, by(patid)
keep if control==0

dtable pre_ddd_acbs post_ddd_acbs pre_ddd_acbs_neuro post_ddd_acbs_neuro pre_ddd_acbs_uro post_ddd_acbs_uro pre_ddd_acbs_cardio post_ddd_acbs_cardio pre_ddd_acbs_endo post_ddd_acbs_endo pre_ddd_acbs_gi post_ddd_acbs_gi pre_ddd_acbs_immune post_ddd_acbs_immune pre_ddd_acbs_rheum post_ddd_acbs_rheum pre_ddd_acbs_resp post_ddd_acbs_resp, by(efi2cat, totals) continuous(, statistics(mean sd)) export(table2.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-two.docx, replace

restore

preserve
collapse (max) pre_ddd_acbs_* post_ddd_acbs_* pre_ddd_acbs post_ddd_acbs gender pat_imd5 age efi2cat control, by(patid)
keep if control==1

dtable pre_ddd_acbs post_ddd_acbs pre_ddd_acbs_neuro post_ddd_acbs_neuro pre_ddd_acbs_uro post_ddd_acbs_uro pre_ddd_acbs_cardio post_ddd_acbs_cardio pre_ddd_acbs_endo post_ddd_acbs_endo pre_ddd_acbs_gi post_ddd_acbs_gi pre_ddd_acbs_immune post_ddd_acbs_immune pre_ddd_acbs_rheum post_ddd_acbs_rheum pre_ddd_acbs_resp post_ddd_acbs_resp, by(efi2cat, totals) continuous(, statistics(mean sd)) export(table2cont.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-two-cont.docx, replace

restore

*CREATE TABLE THREE TRANSITIONS
preserve
keep if tagunique==1
contract control efi2cat pre_ddd_acbs_group post_ddd_acbs_group
rename _freq N
bysort control efi2cat pre_ddd_acbs_group: egen denom = total(N)
gen percent = 100 * N / denom
format percent %5.1f
gen N_percent = string(N) + " (" + string(percent, "%4.1f") + "%)"
order control efi2cat pre_ddd_acbs_group post_ddd_acbs_group N N_percent
sort control efi2cat pre_ddd_acbs_group post_ddd_acbs_group

label define control 0 "Case" 1 "Control"
label values control control
label variable control "Control Group"


putdocx clear
putdocx begin
putdocx paragraph, style(Title)
putdocx text ("Transitions between anticholinergic exposure groups pre and post dementia")
putdocx table transition = data(control efi2cat pre_ddd_acbs_group post_ddd_acbs_group N N_percent), varnames

putdocx table transition(1,1) = ("Control")
putdocx table transition(1,2) = ("Frailty")
putdocx table transition(1,3) = ("Pre-dementia exposure")
putdocx table transition(1,4) = ("Post-dementia exposure")
putdocx table transition(1,5) = ("N")
putdocx table transition(1,6) = ("N (%)")

putdocx table transition(1,.), bold

putdocx save "transition_between_acbs_groups.docx", replace

restore


*ANALYSES, IMPROVING VS TESTS OF DIFFERENCE
preserve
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

keep if tagunique==1
*For table 1, SMDs
*outside of DSH could do 
*install stddiff
*stddiff age gender pat_imd5 ethn efi2cat, by(case)

summarize age if case==1
local mean_age_case = r(mean)
local sd_age_case = r(sd)
summarize age if case==0
local mean_age_control = r(mean)
local sd_age_control = r(sd)
local smd_age = (`mean_age_case' - `mean_age_control') / sqrt((`sd_age_case'^2 + `sd_age_control'^2)/2)
display "SMD for age = " %6.3f `smd_age'

gen female = gender ==2 if !missing(gender)
qui summarize female if case==1
local p1 = r(mean)
qui summarize female if case==0
local p0 = r(mean)
display "SMD for gender = " %6.3f ((`p1'-`p0')/sqrt((`p1'*(1-`p1')+`p0'*(1-`p0'))/2))

gen gold = datatype==1 if !missing(datatype)
qui summarize gold if case==1
local p2 = r(mean)
qui summarize gold if case==0
local p3 = r(mean)
display "SMD for datatype = " %6.3f ((`p2'-`p3')/sqrt((`p2'*(1-`p2')+`p3'*(1-`p3'))/2))

capture program drop smdcalc
program define smdcalc
	syntax varname, BY(varname)
	qui levelsof `varlist', local(levels)
	local sum = 0
	foreach 1 of local levels{
		qui count if `by' == 1 & `varlist' == `1'
		local n1 = r(N)
		qui count if `by' == 0 & `varlist' == `1'
		local n0 = r(N)
		qui count if `by' == 1
		local N1 = r(N)
		qui count if `by' == 0
		local N0 = r(N)
		local p1 = `n1'/`N1'
		local p0 = `n0'/`N0'
		local denominator = (`p1' + `p0')/2
		if `denominator' > 0 {
			local sum = `sum' + (`p1'-`p0')^2/`denominator'
		}
	}
	local smd sqrt(`sum')
	display as text "`varlist': SMD = " as result %6.3f `smd'
end
	
smdcalc ethn, by(case)
smdcalc pat_imd5, by(case)
smdcalc efi2cat, by(case)
smdcalc pre_ddd_acbs_group, by(case)
smdcalc post_ddd_acbs_group, by(case)
	
restore

*EFFECT SIZES
*Margins for change in groups between control and case
preserve

keep if tagunique==1
keep patid case efi2cat pre_ddd_acbs post_ddd_acbs age gender pat_imd5 ethn datatype
expand 2
bysort patid: gen period = _n - 1
gen ddd_acbs = .
replace ddd_acbs = pre_ddd_acbs if period ==0
replace ddd_acbs = post_ddd_acbs if period ==1
label define periodlbl 0 "Pre-dementia" 1 "Post-dementia"
label values period periodlbl
tab period
summ ddd_acbs, detail

mixed ddd_acbs i.case##i.period i.efi2cat age i.gender i.pat_imd5 i.ethn i.datatype || patid:

margins case#period
margins case#period, pwcompare(effects)
margins, dydx(period) over(case)
contrast r.period@case

*Margins for change in groups between any exposure and none, control and case
gen any_acbs = ddd_acbs >0 if !missing(ddd_acbs)
label define anylbl 0 "No exposure" 1 "Exposure"
label values any_acbs anylbl

melogit any_acbs i.case##i.period i.efi2cat age i.gender i.pat_imd5 i.ethn i.datatype || patid:

margins case#period
contrast r.period@case

*Using frailty as a modifier
mixed ddd_acbs i.case##i.period##i.efi2cat age i.gender i.pat_imd5 i.ethn i.datatype || patid:

testparm i.case#i.period#i.efi2cat

margins case#period#efi2cat

margins efi2cat#case, dydx(period)
margins, dydx(period) at (case=(0 1)) over(efi2cat)

restore