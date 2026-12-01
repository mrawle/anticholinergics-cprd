*---------------------------------------------------------------------------------------------------------*
*THIS CODE CREATES A POLYPHARMACY VARIABLE FOR USE IN THE EFI2
*IT LOOKS AT ALL MEDICATIONS PRESCRIBED IN THE 90 DAYS PRIOR TO THE EFI2 SCORE
*IN THIS VERSION, THE INDEX DATE FOR THE EFI2 IS ONE YEAR BEFORE THE DEMENTIA DIAGNOSIS OF A PATIENT
*---------------------------------------------------------------------------------------------------------*
*SET FILEPATHS FOR INPUT AND OUTPUT FILES
local input "S:\CALIBER_21_000660\Working_Datasets\GOLD 2022\patid_Extract_Therapy_all"
local output "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold"
*make output directory if absent
cap mkdir "`output'"
*select local files
local files : dir "`input'" files "*.txt"

use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold_demdates.dta"
isid patid demcert_index

tempfile indexdates
save `indexdates'

*RUN LOOP THROUGH LOCAL FILES, DROPPING ALL BUT PATID ISSUE DATE AND PRODCODE AND DRUGS OUTSIDE THE CALCULATION WINDOW
foreach f of local files{
	di "Processing `f'"
	
	import delimited "`input'/`f'", stringcols(1 5) clear
	keep patid eventdate prodcode
	*get dementia index dates and drop the dates that aren't relevant
	joinby patid using `indexdates'
	drop if missing(demcert_index)
	gen eventdate2 = date(eventdate, "DMY")
	format eventdate2 %td
	drop eventdate
	rename eventdate2 eventdate
	keep if eventdate >= (demcert_index - 365.25*1 - 90) & eventdate <= (demcert_index - 365.25*1)
	duplicates drop patid demcert_index prodcode, force
	local outfile = subinstr("`f'", ".txt", ".dta", .)
	save "`output'/`outfile'", replace
}

*APPEND THE FILES INTO A MASTER FILE
local output "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold"
local files2 : dir "`output'" files "*.dta"

local first = 1

foreach f of local files2 {
	if "`f'" !="master_polypharm_counts.dta" & "`f'" != "usable_polypharm_counts.dta" {
		if `first' {
			use "`output'/`f'", clear
			local first = 0
		}
		else {
			di "Appending `f'"
			append using "`output'/`f'"
		}
	}
}

save "`output'/master_polypharm_counts.dta", replace

*DROP DUPLICATED DRUGS FOR EACH PATIENT, AND CALCULATE AN OVERALL POLYPHARMACY SCORE
use "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold\master_polypharm_counts.dta", clear
duplicates drop patid demcert_index prodcode, force
bysort patid demcert_index: gen polypharmcount = _N
*one row for each patient
bysort patid demcert_index: keep if _n == 1

*GENERATE THE FINAL DEFICITS
*POLYHIGH = 5-9 MEDS
*POLYXS = 10+ MEDS
gen deficit_polyhigh=.
replace deficit_polyhigh=eventdate if polypharmcount>=5 & polypharmcount<=9

gen deficit_polyxs=.
replace deficit_polyxs=eventdate if polypharmcount>=10 & polypharmcount!=.

format deficit_polyhigh %td
format deficit_polyxs %td
keep patid demcert_index deficit_polyhigh deficit_polyxs
isid patid demcert_index

save "S:\CALIBER_21_000660\Code for Upload\Descriptives Paper\second draft\eFI2\datasets\gold\usable_polypharm_counts.dta", replace