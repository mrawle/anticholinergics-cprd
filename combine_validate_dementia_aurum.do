import delimited "PATH:\AURUM\results\all-dementia-aurum-codes-drugs.txt", delimiter("\t") stringcols(1 3) clear
save "PATH:\AURUM\results\all-dementia-aurum-codes-drugs.dta", replace
import delimited "PATH:\AURUM\results\all-dementia-aurum-codes-observation.txt", delimiter("\t") stringcols(1 3) clear
save "PATH:\AURUM\results\all-dementia-aurum-codes-observations.dta", replace
import delimited "PATH:\AURUM\results\hes_ae_aurum.txt", delimiter("\t") stringcols(1) clear
save "PATH:\AURUM\results\hes_ae_aurum.dta", replace
import delimited "PATH:\AURUM\results\hes_apc_aurum.txt", delimiter("\t") stringcols(1) clear
save "PATH:\AURUM\results\hes_apc_aurum.dta", replace
import delimited "PATH:\AURUM\results\hes_apc_epi_aurum.txt", delimiter("\t") stringcols(1) clear
save "PATH:\AURUM\results\hes_apc_epi_aurum.dta", replace
import delimited "PATH:\AURUM\results\hes_apc_hosp_aurum.txt", delimiter("\t") stringcols(1) clear
save "PATH:\AURUM\results\hes_apc_hosp_aurum.dta", replace
import delimited "PATH:\AURUM\results\hes_op_aurum.txt", delimiter("\t") stringcols(1) clear
save "PATH:\AURUM\results\hes_op_aurum.dta", replace

use "PATH:\AURUM\results\all-dementia-aurum-codes-drugs.dta", clear
append using "PATH:\AURUM\results\all-dementia-aurum-codes-observations.dta"
append using "PATH:\AURUM\results\hes_ae_aurum.dta"
append using "PATH:\AURUM\results\hes_apc_aurum.dta"
append using "PATH:\AURUM\results\hes_apc_epi_aurum.dta"
append using "PATH:\AURUM\results\hes_apc_hosp_aurum.dta"
append using "PATH:\AURUM\results\hes_op_aurum.dta"

save "PATH:\AURUM\results\all-dementia-aurum-codes-completefile.dta", replace
use "PATH:\AURUM\results\all-dementia-aurum-codes-completefile.dta", clear
merge m:1 medcodeid using "PATH:\AURUM\reference_documents\dementiafile-aurum-ranking.dta", keep(master match) nogen
replace ranking=release if ranking==.
replace readterm=term if readterm==""
drop originalreadcode cleansedreadcode snomedctconceptid snomedctdescriptionid release v9

replace ranking=1 if prodcodeid!=""
gen certdem=0
replace certdem=1 if ranking==1
bysort patid: egen has_certdem = max(certdem)

preserve
keep patid medcodeid ranking eventdate readterm has_certdem
drop if medcodeid==""
rename medcodeid code
gen source = "med"
tempfile med
save `med'
restore

preserve
keep patid icdcode ranking eventdate readterm has_certdem
drop if icdcode==""
rename icdcode code
gen source = "icd"
tempfile icd
save `icd'
restore

use `med', clear
append using `icd'

save "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-condensedcodes.dta", replace
use "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-condensedcodes.dta", clear

keep if inlist(ranking,2,3)
bysort patid code: keep if _n==1
gen count=1
collapse (sum) has_certdem (count) count, by(code readterm source)
rename has_certdem TP
rename count N
gen FP = N - TP
gen prob_has_certdem = TP / N

drop if N<=20
drop if prob_has_certdem <0.8
gen replace_rank=1
keep code replace_rank

save "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-extracodes.dta", replace

*GENERATE EVENT DATES
use "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-condensedcodes.dta", clear
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "PATH:\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event demcert_index
save "PATH:\AURUM\FOR_USE\certain-dementia-aurum-indexdates.dta", replace
export delimited using "PATH:\AURUM\FOR_USE\certain-dementia-aurum-indexdates.txt", delimiter(tab) replace


*GENERATE EVENT DATES
use "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-condensedcodes.dta", clear
merge m:1 code using "PATH:\AURUM\results\all-dementia-aurum-codes-completefile-extracodes.dta", keep(master match) nogen
replace ranking=replace_rank if replace_rank==1
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "PATH:\derived\aurum-eligibility-abridged-rename.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event demprob_index
save "PATH:\AURUM\FOR_USE\probable-dementia-aurum-indexdates.dta", replace
export delimited using "PATH:\AURUM\FOR_USE\probable-dementia-aurum-indexdates.txt", delimiter(tab) replace
