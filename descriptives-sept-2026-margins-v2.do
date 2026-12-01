*LOAD FULL DESCRIPTIVES DATASET
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\descriptives-sept-2026-full.dta", clear
drop _merge

*SELECT REDUCED CONTROL SAMPLE
merge m:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\firstgencont.dta"
drop _merge

merge m:1 patid using "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\firstgencase.dta"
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

*Table one
preserve
keep if tagunique==1
keep if case==1

dtable age i.gender i.ethn i.pat_imd5 i.datatype i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = X) title(Table 1: Demographics) export(table1.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one.docx, replace

restore
keep if tagunique==1
keep if case==0
dtable age i.gender i.ethn i.pat_imd5 i.datatype i.pre_ddd_acbs_group i.post_ddd_acbs_group i.pre_acbs_group i.post_acbs_group i.pre_acbs_drugcount_group i.post_acbs_drugcount_group, by(efi2cat, totals) sample(, statistics(freq) place(seplabels)) sformat("N=%s" frequency) nformat(%7.2f mean sd) note(Total sample: N = X) title(Table 1: Demographics) export(table1-cont.html, replace)

collect style cell cell_type[column-header], font(, bold)
collect style putdocx, layout(autofitcontents)
collect export table-one-controls.docx, replace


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
        age i.gender i.pat_imd5 i.datatype ///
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
    "S:/CALIBER_21_000660/Code for Upload/Descriptives Paper/ACBS_margins_all_outcomes_ethn_smallercohort.docx", ///
    replace