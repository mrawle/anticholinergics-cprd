import delimited "PATH:\GOLD\results\all-delirium-gold-codes-clinical.txt", delimiter("\t") stringcols(1 3) clear
save "PATH:\GOLD\results\all-delirium-gold-codes-clinical.dta", replace
import delimited "PATH:\GOLD\results\all-delirium-gold-codes-referral.txt", delimiter("\t") stringcols(1 3) clear
save "PATH:\GOLD\results\all-delirium-gold-codes-referral.dta", replace
import delimited "PATH:\GOLD\results\delirium_hes_ae_gold.txt", delimiter("\t") stringcols(1) clear
save "PATH:\GOLD\results\delirium_hes_ae_gold.dta", replace
import delimited "PATH:\GOLD\results\delirium_hes_apc_gold.txt", delimiter("\t") stringcols(1) clear
save "PATH:\GOLD\results\delirium_hes_apc_gold.dta", replace
import delimited "PATH:\GOLD\results\delirium_hes_apc_epi_gold.txt", delimiter("\t") stringcols(1) clear
save "PATH:\GOLD\results\delirium_hes_apc_epi_gold.dta", replace
import delimited "PATH:\GOLD\results\delirium_hes_apc_hosp_gold.txt", delimiter("\t") stringcols(1) clear
save "PATH:\GOLD\results\delirium_hes_apc_hosp_gold.dta", replace
import delimited "PATH:\GOLD\results\delirium_hes_op_gold.txt", delimiter("\t") stringcols(1) clear
save "PATH:\GOLD\results\delirium_hes_op_gold.dta", replace

use "PATH:\GOLD\results\all-delirium-gold-codes-clinical.dta", clear
append using "PATH:\GOLD\results\all-delirium-gold-codes-referral.dta"
append using "PATH:\GOLD\results\delirium_hes_ae_gold.dta"
append using "PATH:\GOLD\results\delirium_hes_apc_gold.dta"
append using "PATH:\GOLD\results\delirium_hes_apc_epi_gold.dta"
append using "PATH:\GOLD\results\delirium_hes_apc_hosp_gold.dta"
append using "PATH:\GOLD\results\delirium_hes_op_gold.dta"

save "PATH:\GOLD\results\all-delirium-gold-codes-completefile.dta", replace
use "PATH:\GOLD\results\all-delirium-gold-codes-completefile.dta", clear
merge m:1 medcode using "PATH:\GOLD\reference_documents\delirium-gold-ranking.dta", keep(master match) nogen
replace ranking=rank2 if ranking==.
replace readterm=readterm2 if readterm==""
drop rank2 readterm2 readcode

gen certdel=0
replace certdel=1 if ranking==1
bysort patid: egen has_certdel = max(certdel)

preserve
keep patid medcode ranking eventdate readterm has_certdel
drop if medcode==""
rename medcode code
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

save "PATH:\GOLD\results\all-delirium-gold-codes-completefile-condensedcodes.dta", replace
use "PATH:\GOLD\results\all-delirium-gold-codes-completefile-condensedcodes.dta", clear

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

save "PATH:\GOLD\results\all-delirium-gold-codes-completefile-extracodes.dta", replace

*GENERATE EVENT DATES
use "PATH:\GOLD\results\all-delirium-gold-codes-completefile-condensedcodes.dta", clear
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "PATH:\derived\gold-start-end-validity-relaxed.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event delcert_index
save "PATH:\GOLD\FOR_USE\certain-delirium-gold-indexdates.dta", replace
export delimited using "PATH:\GOLD\FOR_USE\certain-delirium-gold-indexdates.txt", delimiter(tab) replace


*GENERATE EVENT DATES
use "PATH:\GOLD\results\all-delirium-gold-codes-completefile-condensedcodes.dta", clear
merge m:1 code using "PATH:\GOLD\results\all-delirium-gold-codes-completefile-extracodes.dta", keep(master match) nogen
replace ranking=replace_rank if replace_rank==1
keep if ranking==1
gen double eventdate_s = daily(eventdate, "YMD")
format eventdate_s %td
drop eventdate
rename eventdate_s eventdate
merge m:1 patid using "PATH:\derived\gold-start-end-validity-relaxed.dta"
drop _merge
drop if eventdate < validstart
drop if eventdate > validend
bysort patid: egen first_event = min(eventdate)
format first_event %td
collapse (min) first_event, by(patid)
rename first_event delprob_index
save "PATH:\GOLD\FOR_USE\probable-delirium-gold-indexdates.dta", replace
export delimited using "PATH:\GOLD\FOR_USE\probable-delirium-gold-indexdates.txt", delimiter(tab) replace
