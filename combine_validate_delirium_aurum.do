import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-observation.txt", delimiter("\t") stringcols(1 3) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-observations.dta", replace
import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_ae_aurum.txt", delimiter("\t") stringcols(1) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_ae_aurum.dta", replace
import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_aurum.txt", delimiter("\t") stringcols(1) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_aurum.dta", replace
import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_epi_aurum.txt", delimiter("\t") stringcols(1) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_epi_aurum.dta", replace
import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_hosp_aurum.txt", delimiter("\t") stringcols(1) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_hosp_aurum.dta", replace
import delimited "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_op_aurum.txt", delimiter("\t") stringcols(1) clear
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_op_aurum.dta", replace

use "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-observations.dta", clear
append using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_ae_aurum.dta"
append using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_aurum.dta"
append using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_epi_aurum.dta"
append using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_apc_hosp_aurum.dta"
append using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\delir_hes_op_aurum.dta"

save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025.dta", replace
use "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025.dta", clear
merge m:1 medcodeid using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\reference_documents\deliriumfile-aurum-ranking.dta", keep(master match) nogen
replace ranking=release if ranking==.
replace readterm=term if readterm==""
drop originalreadcode cleansedreadcode snomedctconceptid snomedctdescriptionid release v9

gen certdel=0
replace certdel=1 if ranking==1
bysort patid: egen has_certdel = max(certdel)

preserve
keep patid medcodeid ranking eventdate readterm has_certdel
drop if medcodeid==""
rename medcodeid code
gen source = "med"
tempfile med
save `med'
restore

preserve
keep patid icdcode ranking eventdate readterm has_certdel
drop if icdcode==""
rename icdcode code
gen source = "icd"
tempfile icd
save `icd'
restore

use `med', clear
append using `icd'

save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-condensedcodes.dta", replace
use "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-condensedcodes.dta", clear

keep if inlist(ranking,2,3)
bysort patid code: keep if _n==1
gen count=1
collapse (sum) has_certdel (count) count, by(code readterm source)
rename has_certdel TP
rename count N
gen FP = N - TP
gen prob_has_certdel = TP / N

drop if N<=20
drop if prob_has_certdel <0.8
gen replace_rank=1
keep code replace_rank

save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-extracodes.dta", replace

*GENERATE EVENT DATES
use "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-condensedcodes.dta", clear
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event delcert_index
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\FOR_USE\certain-delirium-aurum-indexdates.dta", replace
export delimited using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\FOR_USE\certain-delirium-aurum-indexdates.txt", delimiter(tab) replace


*GENERATE EVENT DATES
use "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-condensedcodes.dta", clear
merge m:1 code using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\results\all-delirium-aurum-codes-completefile-aug2025-extracodes.dta", keep(master match) nogen
replace ranking=replace_rank if replace_rank==1
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event delprob_index
save "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\FOR_USE\probable-delirium-aurum-indexdates.dta", replace
export delimited using "S:\CALIBER_21_000660\2025 Analyses\2025 Defining Dementia\AURUM\FOR_USE\probable-delirium-aurum-indexdates.txt", delimiter(tab) replace
