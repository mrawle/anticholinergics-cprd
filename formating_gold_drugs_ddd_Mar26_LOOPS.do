*CREATE A SINGLE SHEET DETAILING ALL FORMULATIONS OF MEDICATIONS
*LOOP THROUGH EACH MEDICATION THAT WILL BE INCLUDED
*PRODUCE A FREQUENCY TABLE AND SAVE IN A SINGLE FILE

**NEW DDDS FILE S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\DDD_references\ACBS_ARS_prodcodes_ddd.txt

/*putdocx clear
putdocx begin

local i = 0
local myfilelist : dir "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs" files "*.csv"

foreach f of local myfilelist {
	di "Processing `f'"
	local ++i
	import delimited "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/`f'", stringcols(1 3) clear
	merge m:1 prodcode using "S:/CALIBER_21_000660/2025 Analyses/Anticholinergic Scales/Common_Dosage_Gold/product.dta"
	drop _merge
	drop if patid==""

	*DROP PRESCRIPTIONS PRIOR TO 01/01/2000
	gen startdate = date(eventdate, "DMY")
	format startdate %td
	drop if startdate < td(01jan2000)
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*DROP INELIGIBLE PRESCRIPTIONS
	merge m:m patid using "S:\CALIBER_21_000660\Working_Datasets\derived\gold-start-end-validity.dta"
	drop _merge
	drop if startdate > validend
	drop if startdate < validstart

	*DROP DUPLICATES
	duplicates report
	duplicates drop
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*CLEAN VARIABLES OF USE
	replace productname = lower(productname)
	replace dosage_text = lower(dosage_text)
	
	putdocx paragraph, style(Heading2)
	putdocx text ("File: `f'")
	
	preserve
		contract productname
		rename _freq Frequency
		
		putdocx table t`i' = data(productname Frequency)
	restore
}

putdocx save "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/productname_tables.docx", replace

*/


*PRODUCE DDDS FOR EACH SPECIFIC DRUG
*POTENTIAL PITFALLS
*    1. Small dose drugs (such as volume / mg) with high amounts of daily dose may be incorrectly processed
*    2. Combination therapies may be incorrectly identified, the active agent needs to be selected

**** GOLD DRUGS THAT 1 IS AN ISSUE FOR: Benztropine (2mg), Clemastine (1mg), Tizanidine (1mg), Tolterodine (1-4mg)
**** GOLD DRUGS THAT 2 IS AN ISSUE FOR: Amitryptilline/Perphenazine, Atenolol, Atropine (+eye drops), Brompheniramine, Captopril, Carbidopa-Levodopa, Chlorpheniramine, Chlorthalidone, Codeine, Dimenhydrinate, Diphenhydramine, Dipyridamole, Doxylamine, Entacapone, Fluphenazine, Furosemide, Isosorbide, Loperimide, Metoclopramide, Metoprolol, Morphine, Nifedipine, Nortryptiline, Perphenazine, Promethazine, Psuedoephedrine (plus syrups), Solifenacin, Triamterine
**** GOLD DRUGS WITH OTHER ISSUES: Alverine (fibre granules, no dose), Aripriprazole (400mg suspension for injection), Belladona just plasters, Clidinium (no dose), Fentanyl (per hour patch), Hydrocortisone (creams), Paliperidone (injections), Pramiprexole (0.88mg), Theophylline (franol tablets)

*IMPORT DRUG DATASET AND MERGE WITH PRODUCT DESCRIPTION
clear
local i = 0
local myfilelist : dir "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/" files "*.csv"

foreach f of local myfilelist {
	capture restore
	clear
	di "Processing `f'"
	local base = subinstr("`f'", ".csv" , "", .)
	local ++i
	import delimited "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/`f'", stringcols(1 3) clear
	merge m:1 prodcode using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\Common_Dosage_Gold\product.dta"
	drop _merge
	drop if patid==""

	*DROP PRESCRIPTIONS PRIOR TO 01/01/2000
	gen startdate = date(eventdate, "DMY")
	format startdate %td
	drop if startdate < td(01jan2000)
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*DROP INELIGIBLE PRESCRIPTIONS
	merge m:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\gold-start-end-validity-relaxed.dta"
	drop _merge
	drop if startdate > validend
	drop if startdate < validstart

	*DROP DUPLICATES
	duplicates report
	duplicates drop
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*CLEAN VARIABLES OF USE
	replace productname = lower(productname)
	replace dosage_text = lower(dosage_text)

	*GENERATE PRN VARIABLES //needs fix
	gen prn=0
	replace prn=1 if strpos(dosage_text, "prn")
	replace prn=1 if strpos(dosage_text, "required")
	replace prn=0.5 if strpos(dosage_text, "or")
	replace prn=0.5 if strpos(dosage_text, "either")

	*CLAIM DOSE FROM TEXT	
	local pat101 "([0-9]+\.?[0-9]*)\s*(mg|g|mcg|ng|miligram|microgram|gram|nanogram)s?\s*(?:/\s*([0-9]+\.?[0-9]*)\s*(?:ml|mililitre)s?)?"
	gen doseydose = .
	replace doseydose = real(regexs(1)) if regexm(lower(strength), "`pat101'")
	gen str15 doseydosetype = ""
	replace doseydosetype = regexs(2) if regexm(lower(strength), "`pat101'")
	gen milimils = .
	replace milimils = real(regexs(3)) if regexm(lower(strength), "`pat101'")
	gen str15 milimilstype = ""
	replace milimilstype = regexs(4) if regexm(lower(strength), "`pat101'")
	gen mg = .
	replace mg = doseydose if doseydosetype=="mg" | doseydosetype=="mgs"| doseydosetype=="miligram" | doseydosetype=="miligrams"
	replace mg = doseydose*1000 if doseydosetype=="g" | doseydosetype=="gs"| doseydosetype=="gram" | doseydosetype=="grams"
	replace mg = doseydose/1000 if doseydosetype=="mcg" | doseydosetype=="mcgs"| doseydosetype=="microgram" | doseydosetype=="micrograms"
	replace mg = doseydose/1000000 if doseydosetype=="ng" | doseydosetype=="ngs"| doseydosetype=="nanogram" | doseydosetype=="nanograms"
	gen ml = .
	replace ml = milimils


	*CLAIM DOSE FROM PRODUCT NAME
	gen doseydosealt = .
	replace doseydosealt = real(regexs(1)) if regexm(lower(productname), "`pat101'")
	gen str15 doseydosetypealt = ""
	replace doseydosetypealt = regexs(2) if regexm(lower(productname), "`pat101'")
	gen milimilsalt = .
	replace milimilsalt = real(regexs(3)) if regexm(lower(productname), "`pat101'")
	gen str15 milimilstypealt = ""
	replace milimilstypealt = regexs(4) if regexm(lower(productname), "`pat101'")
	gen mgalt = .
	replace mgalt = doseydosealt if doseydosetypealt=="mg" | doseydosetypealt=="mgs"| doseydosetypealt=="miligram" | doseydosetypealt=="miligrams"
	replace mgalt = doseydosealt*1000 if doseydosetypealt=="g" | doseydosetypealt=="gs"| doseydosetypealt=="gram" | doseydosetypealt=="grams"
	replace mgalt = doseydosealt/1000 if doseydosetypealt=="mcg" | doseydosetypealt=="mcgs"| doseydosetypealt=="microgram" | doseydosetypealt=="micrograms"
	replace mgalt = doseydosealt/1000000 if doseydosetypealt=="ng" | doseydosetypealt=="ngs"| doseydosetypealt=="nanogram" | doseydosetypealt=="nanograms"
	gen mlalt = .
	replace mlalt = milimilsalt
	
	*REPLACEMENT CODES
*ALIMEMAZINE
*ALPRAZOLAM
*ALVERINE
	if "`f'" == "alverine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 5 if lower(productname)=="alvercol granules (norgine pharmaceuticals ltd)"
		replace mg = 5 if lower(productname)=="spasmonal fibre granules (norgine pharmaceuticals ltd)"
		replace mg = 5 if lower(productname)=="sterculia 62% / alverine 0.5% granules"
		replace mg = 5 if lower(productname)=="alverine citrate with sterculia granules"
	}

*AMITRIPTYLINE
	if "`f'" == "amitriptyline_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="amitriptyline 10mg / perphenazine 2mg tablets"
		replace mg = 10 if lower(productname)=="triptafen m 2mg+10mg tablet (goldshield pharmaceuticals ltd)"
		replace mg = 10 if lower(productname)=="perphenazine 2mg with amitriptyline 10mg tablet"
		replace mg = 25 if lower(productname)=="perphenazine 2mg with amitriptyline 25mg tablet"
	}

*AMANTADINE

*ATENOLOL
	if "`f'" == "atenolol_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="atenolol 25mg / bendroflumethiazide 1.25mg capsules"
		replace mg = 50 if lower(productname)=="atenolol 50mg / nifedipine 20mg modified-release capsules"
		replace mg = 50 if lower(productname)=="chlortalidone 12.5mg with atenolol 50mg tablets"
		replace mg = 100 if lower(productname)=="chlortalidone 25mg with atenolol 100mg tablets"
		replace mg = 100 if lower(productname)=="co-tenidone 100mg/25mg tablets"
		replace mg = 100 if lower(productname)=="co-tenidone 100mg/25mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 100 if lower(productname)=="co-tenidone 100mg/25mg tablets (actavis uk ltd)"
		replace mg = 100 if lower(productname)=="co-tenidone 100mg/25mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="co-tenidone 50mg/12.5mg tablets"
		replace mg = 50 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 50 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (mylan)"
		replace mg = 50 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="hydrochlorothiazide with atenolol and amiloride capsule"
		replace mg = 50 if lower(productname)=="kalten capsules (m & a pharmachem ltd)"
		replace mg = 50 if lower(productname)=="nifedipine with atenolol 20mg + 50mg capsule"
		replace mg = 25 if lower(productname)=="tenben 25mg/1.25mg capsules (galen ltd)"
		replace mg = 50 if lower(productname)=="tenif 50mg/20mg modified-release capsules (astrazeneca uk ltd)"
		replace mg = 50 if lower(productname)=="tenoret 50mg/12.5mg tablets (astrazeneca uk ltd)"
		replace mg = 100 if lower(productname)=="tenoretic 100mg/25mg tablets (astrazeneca uk ltd)"
		replace mg = 50 if lower(productname)=="atenolol with amiloride and hydrochlorothiazide capsules"
		replace mg = 50 if lower(productname)=="beta-adalat modified-release capsules (bayer plc)"
		replace mg = 50 if lower(productname)=="amiloride with atenolol with hydrochlorothiazide capsules"
	}

*AMOXAPINE
*ARIPIPRAZOLE
*ASENAPINE

*ATROPINE
	if "`f'" == "atropine_products_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="atropine 0.5% eye drops"
		drop if lower(productname)=="atropine 1% eye drops"
		drop if lower(productname)=="atropine 1% eye drops (martindale pharmaceuticals ltd)"
		drop if lower(productname)=="atropine 1% eye drops 0.5ml unit dose preservative free"
		drop if lower(productname)=="atropine 1% eye ointment"
		replace mg = 0.025 if lower(productname)=="atropine sulphate 0.025mg with diphenoxylate 2.5mg tablets"
		drop if lower(productname)=="atropine sulphate with hypromellose 1% eye drops"
		drop if lower(productname)=="brovon inhalation vapour (torbet laboratories ltd)"
		drop if lower(productname)=="brovon midget inhalation powder (torbet laboratories ltd)"
		replace mg = 0.025 if lower(productname)=="co-phenotrope (diphenoxylate and atropine sulphate) 2.5mg+25micrograms/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="co-phenotrope (diphenoxylate and atropine sulphate) 2.5mg+25micrograms/5ml oral solution sugar free"
		replace mg = 0.025 if lower(productname)=="co-phenotrope 2.5mg/0.025mg tablets"
		replace mg = 0.025 if lower(productname)=="diphenoxylate with atropine 2.5mg +25micrograms tablets"
		replace mg = 0.025 if lower(productname)=="dymotil 2.5mg/25microgram tablets (mercury pharma group ltd)"
		drop if lower(productname)=="homatropine 1% eye drops"
		drop if lower(productname)=="homatropine 2% eye drops"
		drop if lower(productname)=="homatropine 2% eye drops 0.5ml unit dose preservative free"
		drop if lower(productname)=="isopto atropine 1% eye drops (alcon laboratories (uk) ltd)"
		replace mg = 0.025 if lower(productname)=="lomotil 2.5mg/25microgram tablets (amco)"
		drop if lower(productname)=="minims atropine sulfate 1% eye drops 0.5ml unit dose (bausch & lomb uk ltd)"
		replace mg = 10 if lower(productname)=="morphine sulphate and atropine 10mg + 600microgram/ml injection"
		replace ml = 1 if lower(productname)=="morphine sulphate and atropine 10mg + 600microgram/ml injection"
	}

*BACLOFEN
*BELLADONNA
	if "`f'" == "belladonna_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="belladonna adhesive plaster bp 1980 19cm x 12.5cm"
		drop if lower(productname)=="belladonna adhesive plaster bp 1980 28cm x 17.5cm"
		drop if lower(productname)=="belladonna medicated plaster 28cm x 17.5cm"
		drop if lower(productname)=="belladonna medicated plaster 9.5cm x 12.5cm"
		drop if lower(productname)=="belladonna plaster 19cm x 12.5cm (cuxson gerrard & co ltd)"
		drop if lower(productname)=="belladonna plaster 28cm x 17.5cm (cuxson gerrard & co ltd)"
		replace mg = 3 if lower(productname)=="opazimes chewable tablets (strides shasun (uk) ltd)"
	}

*BENZTROPINE
*BROMPHENIRAMINE
	if "`f'" == "brompheniramine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 6 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace ml = 1 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace mg = 6 if lower(productname)=="dimotane expectorant oral solution (wyeth consumer healthcare)"
		replace ml = 1 if lower(productname)=="dimotane expectorant oral solution (wyeth consumer healthcare)"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution (mercury pharma group ltd)"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution (mercury pharma group ltd)"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution (wyeth pharmaceuticals)"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution (wyeth pharmaceuticals)"
		replace mg = 3 if lower(productname)=="dimotane plus paediatric elixir (mercury pharma group ltd)"
		replace ml = 1 if lower(productname)=="dimotane plus paediatric elixir (mercury pharma group ltd)"
		drop if lower(productname)=="dimotapp la tablet (wyeth consumer healthcare)"
		replace mg = 2 if lower(productname)=="pseudoephedrine 15mg/5ml / brompheniramine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 15mg/5ml / brompheniramine 2mg/5ml oral solution sugar fr3ee"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / brompheniramine 4mg/5ml oral solution sugar free"
		replace mg = 4 if lower(productname)=="pseudoephedrine 30mg/5ml / brompheniramine 4mg/5ml oral solution sugar free"
		drop if lower(productname)=="pseudoephedrine with brompheniramine & codeine phosphate oral solution"
	}

*BUPROPION
*CAPTOPRIL
	if "`f'" == "captopril_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 50 if lower(productname)=="acezide 25mg/50mg tablets (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 50 if lower(productname)=="capozide 25mg/50mg tablets (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="capozide ls 12.5mg/25mg tablets (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="capozide ls tablet (e r squibb and sons ltd)"
		replace mg = 50 if lower(productname)=="capto-co 25mg+50mg tablet (ivax pharmaceuticals uk ltd)"
		replace mg = 25 if lower(productname)=="captopril 25mg with hydrochlorothiazide 12.5mg tablets"
		replace mg = 50 if lower(productname)=="captopril 50mg with hydrochlorothiazide 25mg tablets"
		replace mg = 25 if lower(productname)=="co-zidocapt 12.5mg/25mg tablets"
		replace mg = 50 if lower(productname)=="co-zidocapt 25mg/50mg tablets"
		replace mg = 25 if lower(productname)=="hydrochlorothiazide with captopril 12.5mg with 25mg tablet"
		replace mg = 50 if lower(productname)=="hydrochlorothiazide with captopril 25mg with 50mg tablet"
	}

*CARBEMAZEPINE
*CARBIDOPA-LEVODOPA
	if "`f'" == "carbidopa-levodopa_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="caramet 25mg/100mg cr tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="caramet 50mg/200mg cr tablets (teva uk ltd)"
		replace mg = 10 if lower(productname)=="carbidopa 10mg with levodopa 100mg tablets"
		replace mg = 12.5 if lower(productname)=="carbidopa 12.5mg with levodopa 50mg tablets"
		replace mg = 25 if lower(productname)=="carbidopa 25mg with levodopa 100mg modified-release tablets"
		replace mg = 25 if lower(productname)=="carbidopa 25mg with levodopa 100mg tablets"
		replace mg = 50 if lower(productname)=="carbidopa 50mg with levodopa 200mg modified-release tablets"
		replace mg = 10 if lower(productname)=="co-careldopa 10mg/100mg tablets"
		replace mg = 10 if lower(productname)=="co-careldopa 10mg/100mg tablets (teva uk ltd)"
		replace mg = 12.5 if lower(productname)=="co-careldopa 12.5mg/50mg tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg modified-release tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg tablets (teva uk ltd)"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral solution"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral suspension"
		replace ml = 5 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral suspension"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/250mg tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/250mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="co-careldopa 50mg/200mg modified-release tablets"
		replace mg = 50 if lower(productname)=="co-careldopa 50mg/200mg modified-release tablets (a a h pharmaceuticals ltd)"
		replace mg = 5 if lower(productname)=="co-careldopa 5mg/20mg/1ml intestinal gel 100ml cassette"
		replace mg = 25 if lower(productname)=="half sinemet cr 25mg+100mg tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="half sinemet cr 25mg/100mg tablets (merck sharp & dohme ltd)"
		replace mg = 25 if lower(productname)=="lecado 25mg+100mg modified-release tablet (sandoz ltd)"
		replace mg = 50 if lower(productname)=="lecado 50mg+200mg modified-release tablet (sandoz ltd)"
		replace mg = 25 if lower(productname)=="levodopa 100mg / carbidopa 25mg / entacapone 200mg tablets"
		replace mg = 31.25 if lower(productname)=="levodopa 125mg / carbidopa 31.25mg / entacapone 200mg tablets"
		replace mg = 37.5 if lower(productname)=="levodopa 150mg / carbidopa 37.5mg / entacapone 200mg tablets"
		replace mg = 43.75 if lower(productname)=="levodopa 175mg / carbidopa 43.75mg / entacapone 200mg tablets"
		replace mg = 50 if lower(productname)=="levodopa 200mg / carbidopa 50mg / entacapone 200mg tablets"
		replace mg = 12.5 if lower(productname)=="levodopa 50mg / carbidopa 12.5mg / entacapone 200mg tablets"
		replace mg = 10 if lower(productname)=="levodopa with carbidopa 100mg + 10mg tablet"
		replace mg = 25 if lower(productname)=="levodopa with carbidopa 100mg + 25mg modified-release tablet"
		replace mg = 25 if lower(productname)=="levodopa with carbidopa 100mg + 25mg tablet"
		replace mg = 50 if lower(productname)=="levodopa with carbidopa 200mg + 50mg modified-release tablet"
		replace mg = 25 if lower(productname)=="levodopa with carbidopa 250mg + 25mg tablet"
		replace mg = 12.5 if lower(productname)=="levodopa with carbidopa 50mg + 12.5mg tablet"
		replace mg = 25 if lower(productname)=="levodopa with carbidopa and entacapone 100mg + 25mg + 200mg tablet"
		replace mg = 31.25 if lower(productname)=="levodopa with carbidopa and entacapone 125mg + 31.25mg + 200mg tablet"
		replace mg = 37.5 if lower(productname)=="levodopa with carbidopa and entacapone 150mg + 37.5mg + 200mg tablet"
		replace mg = 50 if lower(productname)=="levodopa with carbidopa and entacapone 200mg + 50mg + 200mg tablet"
		replace mg = 12.5 if lower(productname)=="levodopa with carbidopa and entacapone 50mg + 12.5mg + 200mg tablet"
		replace mg = 18.75 if lower(productname)=="levodopa with carbidopa and entacapone 75mg + 18.75mg + 200mg tablet"
		replace mg = 25 if lower(productname)=="sastravi 100mg/25mg/200mg tablets (actavis uk ltd)"
		replace mg = 31.25 if lower(productname)=="sastravi 125mg/31.25mg/200mg tablets (actavis uk ltd)"
		replace mg = 37.5 if lower(productname)=="sastravi 150mg/37.5mg/200mg tablets (actavis uk ltd)"
		replace mg = 43.75 if lower(productname)=="sastravi 175mg/43.75mg/200mg tablets (actavis uk ltd)"
		replace mg = 50 if lower(productname)=="sastravi 200mg/50mg/200mg tablets (actavis uk ltd)"
		replace mg = 12.5 if lower(productname)=="sastravi 50mg/12.5mg/200mg tablets (actavis uk ltd)"
		replace mg = 18.75 if lower(productname)=="sastravi 75mg/18.75mg/200mg tablets (actavis uk ltd)"
		replace mg = 10 if lower(productname)=="sinemet 10mg/100mg tablets (lexon (uk) ltd)"
		replace mg = 10 if lower(productname)=="sinemet 10mg/100mg tablets (merck sharp & dohme ltd)"
		replace mg = 10 if lower(productname)=="sinemet 110 tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 12.5 if lower(productname)=="sinemet 12.5mg/50mg tablets (merck sharp & dohme ltd)"
		replace mg = 25 if lower(productname)=="sinemet 25mg/250mg tablets (merck sharp & dohme ltd)"
		replace mg = 25 if lower(productname)=="sinemet 275 tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 12.5 if lower(productname)=="sinemet 62.5 tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 50 if lower(productname)=="sinemet cr 50mg+200mg tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 50 if lower(productname)=="sinemet cr 50mg/200mg tablets (merck sharp & dohme ltd)"
		replace mg = 25 if lower(productname)=="sinemet plus 25mg/100mg tablets (merck sharp & dohme ltd)"
		replace mg = 25 if lower(productname)=="sinemet plus tablet (bristol-myers squibb pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="stalevo 100mg/25mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 31.25 if lower(productname)=="stalevo 125mg/31.25mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 37.5 if lower(productname)=="stalevo 150mg/37.5mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 43.75 if lower(productname)=="stalevo 175mg/43.75mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 50 if lower(productname)=="stalevo 200mg/50mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 12.5 if lower(productname)=="stalevo 50mg/12.5mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 18.75 if lower(productname)=="stalevo 75mg/18.75mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 25 if lower(productname)=="stanek 100mg/25mg/200mg tablets (teva uk ltd)"
		replace mg = 31.25 if lower(productname)=="stanek 125mg/31.25mg/200mg tablets (teva uk ltd)"
		replace mg = 37.5 if lower(productname)=="stanek 150mg/37.5mg/200mg tablets (teva uk ltd)"
		replace mg = 43.75 if lower(productname)=="stanek 175mg/43.75mg/200mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="stanek 200mg/50mg/200mg tablets (teva uk ltd)"
		replace mg = 12.5 if lower(productname)=="stanek 50mg/12.5mg/200mg tablets (teva uk ltd)"
		replace mg = 18.75 if lower(productname)=="stanek 75mg/18.75mg/200mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="tilolec 200mg/50mg modified-release tablets (tillomed laboratories ltd)"
	}

*CARISOPRODOL
*CETIRIZINE
*CHLORPHENIRAMINE
	if "`f'" == "chlorphenamine___chlorpheniramine_maleate_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="ephedrine hydrochloride 15mg / chlorphenamine 10mg tablets"
		replace mg = 4 if lower(productname)=="contac 400 modified-release capsules (glaxosmithkline consumer healthcare)"
		replace mg = 0.4 if lower(productname)=="galpseud plus linctus (thornton & ross ltd)"
		replace ml = 1 if lower(productname)=="galpseud plus linctus (thornton & ross ltd)"
		replace mg = 10 if lower(productname)=="haymine tablets (chemidex pharma ltd)"
		replace mg = 4 if lower(productname)=="phenylpropanolamine 50mg / chlorphenamine 4mg modified-release capsules"
		replace mg = 2 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		drop if lower(productname)=="pseudoephedrine with chlorphenamine & pholcodine oral solution"
	}

*CHLORPROMAZINE
*CHLORTHALIDONE
	if "`f'" == "chlorthalidone___chlortalidone_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="atenolol 100mg with chlortalidone 25mg tablets"
		replace mg = 12.5 if lower(productname)=="atenolol 50mg with chlortalidone 12.5mg tablets"
		replace mg = 12.5 if lower(productname)=="chlortalidone 12.5mg with atenolol 50mg tablets"
		replace mg = 25 if lower(productname)=="chlortalidone 25mg with atenolol 100mg tablets"
		replace mg = 25 if lower(productname)=="co-tenidone 100mg/25mg tablets"
		replace mg = 25 if lower(productname)=="co-tenidone 100mg/25mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="co-tenidone 100mg/25mg tablets (actavis uk ltd)"
		replace mg = 25 if lower(productname)=="co-tenidone 100mg/25mg tablets (teva uk ltd)"
		replace mg = 12.5 if lower(productname)=="co-tenidone 50mg/12.5mg tablets"
		replace mg = 12.5 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 12.5 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (mylan)"
		replace mg = 12.5 if lower(productname)=="co-tenidone 50mg/12.5mg tablets (teva uk ltd)"
		replace mg = 50 if lower(productname)=="kalspare tablet (dominion pharma)"
		replace mg = 50 if lower(productname)=="kalspare tablets (dhp healthcare ltd)"
		replace mg = 12.5 if lower(productname)=="tenoret 50mg/12.5mg tablets (astrazeneca uk ltd)"
		replace mg = 25 if lower(productname)=="tenoretic 100mg/25mg tablets (astrazeneca uk ltd)"
		replace mg = 50 if lower(productname)=="triamterene 50mg / chlortalidone 50mg tablets"
	}

*CIMETIDINE
	if "`f'" == "cimetidine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="algitec chewable tablet (glaxosmithkline consumer healthcare)"
		drop if lower(productname)=="algitec liquid (glaxosmithkline consumer healthcare)"
		replace mg = 100 if lower(productname)=="cimetidine 100mg with sodium alginate 250mg/5ml suspension"
		replace ml = 5 if lower(productname)=="cimetidine 100mg with sodium alginate 250mg/5ml suspension"
	}

*CLEMASTINE
*CLIDINIUM
	if "`f'" == "clidinium_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="libraxin tablet (roche products ltd)"
	}		

*CLOMIPRAMINE
*CLORAZEPATE
*CLOZAPINE
*CODEINE
	if "`f'" == "codeine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 8 if lower(productname)=="aspirin 400mg with codeine 8mg dispersible tablets"
		replace mg = 8 if lower(productname)=="aspirin 400mg with codeine 8mg tablets"
		replace mg = 8 if lower(productname)=="aspirin 500mg / codeine 8mg dispersible tablets sugar free"
		replace mg = 8 if lower(productname)=="aspirin 500mg / codeine 8mg soluble tablets"
		replace mg = 1.14 if lower(productname)=="benylin with codeine oral solution (pfizer consumer healthcare ltd)"
		replace ml = 1 if lower(productname)=="benylin with codeine oral solution (pfizer consumer healthcare ltd)"
		replace mg = 8 if lower(productname)=="boots paracetamol and codeine extra capsules (the boots company plc)"
		replace mg = 12.8 if lower(productname)=="co-codamol 12.8mg/500mg tablets"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg capsules"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg effervescent tablets sugar free"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg tablets"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg tablets (actavis uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (a a h pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (actavis uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (am distributions (yorkshire) ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (amco)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (de pharmaceuticals)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (j m mcgill ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (kent pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (mawdsley-brooks & company ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (phoenix healthcare distribution ltd)"
		drop if lower(productname)=="co-codamol 30mg/500mg caplets (waymade healthcare plc)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg caplets (wockhardt uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg capsules (a a h pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg capsules (teva uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent powder sachets sugar free"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent tablets"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent tablets (amco)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent tablets (fannin uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent tablets (zentiva)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (alliance healthcare (distribution) ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (almus pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (ivax pharmaceuticals uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (kent pharmaceuticals ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (sandoz ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (wockhardt uk ltd)"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets (zentiva)"
		replace mg = 60 if lower(productname)=="co-codamol 60mg/1000mg effervescent powder sachets sugar free"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg dispersible tablet (rhone-poulenc rorer ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg effervescent tablet (numark management ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg tablet (berk pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg tablet (family health)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg tablet (m & a pharmachem ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg+500mg tablet (nucare plc)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (a a h pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (actavis uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (de pharmaceuticals)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (kent pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (vantage)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets (wockhardt uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg capsules"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg capsules (a a h pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets (a a h pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets (almus pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets (fannin uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets (mylan)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets (zentiva)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (actavis uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (ivax pharmaceuticals uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (kent pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (mylan)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (teva uk ltd)"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets (zentiva)"
		replace mg = 8 if lower(productname)=="co-codaprin 8mg with 400mg tablets"
		replace mg = 8 if lower(productname)=="co-codaprin 8mg/400mg dispersible tablets"
		replace mg = 8 if lower(productname)=="co-codaprin 8mg/400mg tablets"
		replace mg = 20 if lower(productname)=="codafen continus tablets (napp pharmaceuticals ltd)"
		replace mg = 8 if lower(productname)=="codeine 8mg with aspirin 500mg soluble tablets"
		replace mg = 3 if lower(productname)=="codeine oral solution (co-operative)"
		replace ml = 1 if lower(productname)=="codeine oral solution (co-operative)"
		replace mg = 12.8 if lower(productname)=="codeine phosphate 12.8mg with paracetamol 500mg tablets"
		replace mg = 15 if lower(productname)=="codeine phosphate 15mg with paracetamol 500mg tablets"
		replace mg = 30 if lower(productname)=="codeine phosphate 30mg with paracetamol 500mg capsules"
		replace mg = 30 if lower(productname)=="codeine phosphate 30mg with paracetamol 500mg effervescent powder sugar free"
		replace mg = 30 if lower(productname)=="codeine phosphate 30mg with paracetamol 500mg effervescent tablets"
		replace mg = 30 if lower(productname)=="codeine phosphate 30mg with paracetamol 500mg tablets"
		replace mg = 60 if lower(productname)=="codeine phosphate 60mg with paracetamol 1000mg effervescent powder sugar free"
		replace mg = 8 if lower(productname)=="codeine phosphate 8mg with aspirin 400mg tablets"
		replace mg = 8 if lower(productname)=="codeine phosphate 8mg with aspirin 400mg with caffeine dispersible tablets"
		replace mg = 8 if lower(productname)=="codeine phosphate 8mg with paracetamol 500mg capsules"
		replace mg = 8 if lower(productname)=="codeine phosphate 8mg with paracetamol 500mg effervescent tablets"
		replace mg = 8 if lower(productname)=="codeine phosphate 8mg with paracetamol 500mg tablets"
		replace mg = 5 if lower(productname)=="codeine phosphate oral solution (william ransom)"
		replace ml = 1 if lower(productname)=="codeine phosphate oral solution (william ransom)"
		drop if lower(productname)=="codeine phosphate with dicycloverine with salts liquid"
		drop if lower(productname)=="codeine phosphate with diphenhydramine with paracetamol with phenylephrine with caffeine with vitamin c tablets"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg capsules (amco)"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg effervescent tablets (amco)"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg tablets (amco)"
		replace mg = 8 if lower(productname)=="codis 500 dispersible tablets (reckitt benckiser healthcare (uk) ltd)"
		replace mg = 12.8 if lower(productname)=="cuprofen plus tablets (ssl international plc)"
		drop if lower(productname)=="diarrest liquid (galen ltd)"
		replace mg = 2 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace ml = 1 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace mg = 12.8 if lower(productname)=="ibuprofen 200mg / codeine 12.8mg tablets"
		replace mg = 20 if lower(productname)=="ibuprofen 300mg modified-release / codeine 20mg tablets"
		replace mg = 12.5 if lower(productname)=="ibuprofen and codeine 200mg + 12.5mg tablet"
		replace mg = 5 if lower(productname)=="kaolin light 1.5g/5ml / codeine 5mg/5ml oral suspension sugar free"
		replace ml = 5 if lower(productname)=="kaolin light 1.5g/5ml / codeine 5mg/5ml oral suspension sugar free"
		replace mg = 15 if lower(productname)=="kapake 15mg/500mg tablets (galen ltd)"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg capsules (galen ltd)"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg effervescent tablets (galen ltd)"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg tablets (galen ltd)"
		replace mg = 30 if lower(productname)=="kapake insts 30mg/500mg effervescent powder sachets (galen ltd)"
		replace mg = 60 if lower(productname)=="kapake insts 60mg/1000mg effervescent powder sachets (galen ltd)"
		replace mg = 30 if lower(productname)=="medocodene 30mg/500mg capsules (ucb pharma ltd)"
		replace mg = 30 if lower(productname)=="medocodene 30mg/500mg effervescent tablets (mylan)"
		replace mg = 8 if lower(productname)=="migraleve - 1 tablet (pfizer consumer healthcare ltd)"
		replace mg = 8 if lower(productname)=="migraleve - 2 8mg+500mg tablet (pfizer consumer healthcare ltd)"
		replace mg = 8 if lower(productname)=="migraleve pink tablets (mcneil products ltd)"
		replace mg = 8 if lower(productname)=="migraleve yellow tablets (mcneil products ltd)"
		replace mg = 12.8 if lower(productname)=="nurofen plus tablets (reckitt benckiser healthcare (uk) ltd)"
		replace mg = 10 if lower(productname)=="painex caplets (sandoz ltd)"
		replace mg = 60 if lower(productname)=="paracetamol 1000mg with codeine phosphate 60mg effervescent powder sugar free"
		replace mg = 10 if lower(productname)=="paracetamol 400mg with codeine phosphate 10mg with diphenhydramine 5mg & caffeine 50mg tablet"
		replace mg = 10 if lower(productname)=="paracetamol 450mg with codeine phosphate 10mg with doxylamine 5mg & caffeine 30mg tablet"
		replace mg = 12.8 if lower(productname)=="paracetamol 500mg with codeine 12.8mg tablet"
		replace mg = 12.8 if lower(productname)=="paracetamol 500mg with codeine phosphate 12.8mg & caffeine 30mg effervescent tablet"
		replace mg = 30 if lower(productname)=="paracetamol 500mg with codeine phosphate 30 mg tablet"
		replace mg = 30 if lower(productname)=="paracetamol 500mg with codeine phosphate 30mg capsule"
		replace mg = 30 if lower(productname)=="paracetamol 500mg with codeine phosphate 30mg effervescent powder sugar free"
		replace mg = 30 if lower(productname)=="paracetamol 500mg with codeine phosphate 30mg effervescent tablet"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg & buclizine 6.25mg"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg & caffeine 30mg capsule"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg & caffeine 30mg effervescent tablet"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg & caffeine 30mg tablet"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg capsule"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg effervescent tablet"
		replace mg = 8 if lower(productname)=="paracetamol 500mg with codeine phosphate 8mg tablet"
		drop if lower(productname)=="paracetamol with codeine & buclizine tablet"
		drop if lower(productname)=="paracetamol with diphenhydramine with codeine with phenylephrine with caffeine & vitamin c tablet"
		replace mg = 15 if lower(productname)=="paracetamol500mg with codeine phosphate 15mg tablet"
		replace mg = 8 if lower(productname)=="paracodol 8mg/500mg capsules (bayer plc)"
		replace mg = 8 if lower(productname)=="paracodol 8mg/500mg effervescent tablets (bayer plc)"
		replace mg = 10 if lower(productname)=="propain caplet (sankyo pharma uk ltd)"
		replace mg = 10 if lower(productname)=="propain caplets (ceuta healthcare ltd)"
		replace mg = 10 if lower(productname)=="propain plus tablet (ceuta healthcare ltd)"
		drop if lower(productname)=="pseudoephedrine with brompheniramine & codeine phosphate oral solution"
		replace mg = 15 if lower(productname)=="pulmo bailly oral solution (dendron ltd)"
		replace ml = 1 if lower(productname)=="pulmo bailly oral solution (dendron ltd)"
		replace mg = 8 if lower(productname)=="solpadeine capsule (glaxosmithkline consumer healthcare)"
		replace mg = 12.8 if lower(productname)=="solpadeine max 12.8mg/500mg tablets (omega pharma ltd)"
		replace mg = 12.8 if lower(productname)=="solpadeine max soluble tablets (omega pharma ltd)"
		replace mg = 8 if lower(productname)=="solpadeine plus capsules (omega pharma ltd)"
		replace mg = 8 if lower(productname)=="solpadeine plus soluble tablets (omega pharma ltd)"
		replace mg = 8 if lower(productname)=="solpadeine plus tablets (omega pharma ltd)"
		replace mg = 8 if lower(productname)=="solpadeine soluble tablet (glaxosmithkline consumer healthcare)"
		replace mg = 8 if lower(productname)=="solpadeine tablet (glaxosmithkline consumer healthcare)"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg caplets (sanofi)"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg capsules (sanofi)"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg effervescent tablets (sanofi)"
		replace mg = 12.8 if lower(productname)=="solpaflex tablets (glaxosmithkline consumer healthcare)"
		replace mg = 10 if lower(productname)=="syndol caplets (sanofi)"
		replace mg = 10 if lower(productname)=="syndol easy to swallow tablet (ssl international plc)"
		replace mg = 10 if lower(productname)=="syndol tablet (ssl international plc)"
		replace mg = 16 if lower(productname)=="terpin 32.5mg/5ml / codeine 16mg/5ml linctus"
		replace ml = 5 if lower(productname)=="terpin 32.5mg/5ml / codeine 16mg/5ml linctus"
		replace mg = 30 if lower(productname)=="tylex 30mg/500mg capsules (ucb pharma ltd)"
		replace mg = 30 if lower(productname)=="tylex 30mg/500mg effervescent tablets (ucb pharma ltd)"
		replace mg = 8 if lower(productname)=="ultramol soluble tablets (zentiva)"
		replace mg = 8 if lower(productname)=="veganin tablets (omega pharma ltd)"
		replace mg = 30 if lower(productname)=="zapain 30mg/500mg capsules (amco)"
		replace mg = 30 if lower(productname)=="zapain 30mg/500mg tablets (amco)"
	}

*COLCHICINE
*CYPROHEPTADINE
*DARIFENACIN
*DESLORATADINE
*DIAZEPAM
*DICYCLOMINE
	if "`f'" == "dicyclomine___dicycloverine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="codeine phosphate with dicycloverine with salts liquid"
		drop if lower(productname)=="diarrest liquid (galen ltd)"
		replace mg = 20 if lower(productname)=="dicycloverine hcl with alkalis with simeticone gel"
		replace mg = 20 if lower(productname)=="kolanticon gel (peckforton pharmaceuticals ltd)"
		replace mg = 20 if lower(productname)=="merbentyl 20 tablets (sanofi)"
		
	}

*DIGOXIN
	if "`f'" == "digoxin_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.125 if lower(productname)=="lanoxin 125 tablets (aspen pharma trading ltd)"
	}

*DIMENHYDRINATE
	if "`f'" == "dimenhydrinate_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 40 if lower(productname)=="arlevert tablets (hampton pharmaceuticals ltd)"
		replace mg = 40 if lower(productname)=="cinnarizine 20mg / dimenhydrinate 40mg tablets"
		replace mg = 40 if lower(productname)=="dimenhydrinate with cinnarizine 40mg+20mg tablets"
	}

*DIPHENYDRAMINE
	if "`f'" == "diphenhydramine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 14 if lower(productname)=="adult meltus night time syrup (ssl international plc)"
		replace mg = 12.5 if lower(productname)=="ammonium chloride 100mg/5ml / diphenhydramine 12.5mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="ammonium chloride 100mg/5ml / diphenhydramine 12.5mg/5ml oral solution sugar free"
		drop if lower(productname)=="benadryl skin allergy relief cream (mcneil products ltd)"
		drop if lower(productname)=="benadryl skin allergy relief lotion (pfizer consumer healthcare ltd)"
		drop if lower(productname)=="benadryl skin allergy relief lotion (pfizer consumer healthcare ltd)"
		replace mg = 2.8 if lower(productname)=="benylin chesty coughs original oral solution (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="benylin chesty coughs original oral solution (mcneil products ltd)"
		replace mg = 2.8 if lower(productname)=="benylin cough & congestion oral solution (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="benylin cough & congestion oral solution (mcneil products ltd)"
		replace mg = 2.8 if lower(productname)=="benylin dry coughs night syrup (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="benylin dry coughs night syrup (mcneil products ltd)"
		replace mg = 2.8 if lower(productname)=="benylin mucus cough night oral solution (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="benylin mucus cough night oral solution (mcneil products ltd)"
		replace mg = 2.8 if lower(productname)=="benylin with codeine oral solution (pfizer consumer healthcare ltd)"
		replace ml = 1 if lower(productname)=="benylin with codeine oral solution (pfizer consumer healthcare ltd)"
		drop if lower(productname)=="caladryl cream (warner lambert uk ltd)"
		drop if lower(productname)=="chesty cough oral solution (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="codeine phosphate with diphenhydramine with paracetamol with phenylephrine with caffeine with vitamin c tablets"
		replace mg = 2.5 if lower(productname)=="cough nurse night time liquid (glaxosmithkline consumer healthcare)"
		replace ml = 1 if lower(productname)=="cough nurse night time liquid (glaxosmithkline consumer healthcare)"
		replace mg = 2 if lower(productname)=="covonia night time formula oral solution (thornton & ross ltd)"
		replace ml = 1 if lower(productname)=="covonia night time formula oral solution (thornton & ross ltd)"
		replace mg = 6.5 if lower(productname)=="dextromethorphan 14mg with diphenydramine hcl 6.5mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="dextromethorphan 14mg with diphenydramine hcl 6.5mg/5ml oral solution"
		replace mg = 10 if lower(productname)=="diphenhydramine 10mg/5ml / dextromethorphan 6.65mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="diphenhydramine 10mg/5ml / dextromethorphan 6.65mg/5ml oral solution sugar free"
		replace mg = 12.5 if lower(productname)=="diphenhydramine 12.5mg/5ml / pholcodine 3.75mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="diphenhydramine 12.5mg/5ml / pholcodine 3.75mg/5ml oral solution"
		drop if lower(productname)=="diphenhydramine 2% cream"
		replace mg = 14 if lower(productname)=="diphenhydramine with ammonium chloride and menthol 14mg+135mg+1.1mg oral solution sugar free"
		replace mg = 7 if lower(productname)=="diphenhydramine with sodium citrate 7mg with 28.5mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="diphenhydramine with sodium citrate 7mg with 28.5mg/5ml oral solution"
		drop if lower(productname)=="diphenhydramine with zinc oxide and racemic camphor cream"
		drop if lower(productname)=="diphenydramine with ammonium chloride oral solution"
		drop if lower(productname)=="histergan 2% cream (norma chemicals ltd)"
		drop if lower(productname)=="lloydspharmacy antihistamine 2% cream (lloyds pharmacy ltd)"
		replace mg = 5 if lower(productname)=="paracetamol 400mg with codeine phosphate 10mg with diphenhydramine 5mg & caffeine 50mg tablet"
		replace mg = 25 if lower(productname)=="paracetamol 500mg / diphenhydramine 25mg tablets"
		drop if lower(productname)=="paracetamol with diphenhydramine with codeine with phenylephrine with caffeine & vitamin c tablet"
		replace mg = 5 if lower(productname)=="propain caplet (sankyo pharma uk ltd)"
		replace mg = 5 if lower(productname)=="propain caplets (ceuta healthcare ltd)"
		drop if lower(productname)=="pseudoephedrine with dextromethorphan diphenhydramine & menthol oral solution"
		replace mg = 2.5 if lower(productname)=="tixycolds syrup sugar free (novartis consumer health uk ltd)"
		replace ml = 1 if lower(productname)=="tixycolds syrup sugar free (novartis consumer health uk ltd)"
	}

*DIPYRIDAMOLE
	if "`f'" == "dipyridamole_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="asasantin retard capsules (boehringer ingelheim ltd)"
		replace mg = 200 if lower(productname)=="asasantin retard capsules (mawdsley-brooks & company ltd)"
		replace mg = 200 if lower(productname)=="aspirin 25mg with dipyridamole 200mg modified-release capsules"
		replace mg = 200 if lower(productname)=="dipyridamole 200mg modified-release / aspirin 25mg capsules"
		replace mg = 200 if lower(productname)=="dipyridamole 200mg modified-release / aspirin 25mg capsules (a a h pharmaceuticals ltd)"
	}

*DISOPYRAMIDE
*DOXEPIN
	if "`f'" == "doxepin_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="doxepin 5% cream"
		drop if lower(productname)=="xepin 5% cream (bioglan laboratories ltd)"
		drop if lower(productname)=="xepin 5% cream (cambridge healthcare supplies ltd)"
	}

*DOXYLAMINE
	if "`f'" == "doxylamine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 5 if lower(productname)=="painex caplets (sandoz ltd)"
		replace mg = 5 if lower(productname)=="paracetamol 450mg with codeine phosphate 10mg with doxylamine 5mg & caffeine 30mg tablet"
		replace mg = 5 if lower(productname)=="propain plus tablet (ceuta healthcare ltd)"
		replace mg = 5 if lower(productname)=="syndol caplets (sanofi)"
		replace mg = 5 if lower(productname)=="syndol easy to swallow tablet (ssl international plc)"
		replace mg = 5 if lower(productname)=="syndol tablet (ssl international plc)"
	}

*ENTACAPONE
	if "`f'" == "entacapone_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="levodopa 100mg / carbidopa 25mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 125mg / carbidopa 31.25mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 150mg / carbidopa 37.5mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 175mg / carbidopa 43.75mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 200mg / carbidopa 50mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 50mg / carbidopa 12.5mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 100mg + 25mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 125mg + 31.25mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 150mg + 37.5mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 200mg + 50mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 50mg + 12.5mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="levodopa with carbidopa and entacapone 75mg + 18.75mg + 200mg tablet"
		replace mg = 200 if lower(productname)=="sastravi 100mg/25mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 125mg/31.25mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 150mg/37.5mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 175mg/43.75mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 200mg/50mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 50mg/12.5mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="sastravi 75mg/18.75mg/200mg tablets (actavis uk ltd)"
		replace mg = 200 if lower(productname)=="stalevo 100mg/25mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 125mg/31.25mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 150mg/37.5mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 175mg/43.75mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 200mg/50mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 50mg/12.5mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stalevo 75mg/18.75mg/200mg tablets (orion pharma (uk) ltd)"
		replace mg = 200 if lower(productname)=="stanek 100mg/25mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 125mg/31.25mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 150mg/37.5mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 175mg/43.75mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 200mg/50mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 50mg/12.5mg/200mg tablets (teva uk ltd)"
		replace mg = 200 if lower(productname)=="stanek 75mg/18.75mg/200mg tablets (teva uk ltd)"
	}

*FENTANYL - dose is in mcg/hr for transdermal patches, ammend ddd in chart
*FESOTERODINE
*FLAVOXATE
	if "`f'" == "flavoxate_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="urispas 200 tablets (recordati pharmaceuticals ltd)"
	}

*FLUPHENAZINE
	if "`f'" == "fluphenazine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.5 if lower(productname)=="fluphenazine with nortriptyline 500microgramswith10mg tablet"
		replace mg = 1.5 if lower(productname)=="motipress tablets (sanofi-synthelabo ltd)"
		replace mg = 0.5 if lower(productname)=="motival 10mg/500microgram tablets (sanofi)"
		replace mg = 0.5 if lower(productname)=="nortriptyline 10mg / fluphenazine 500microgram tablets"
		replace mg = 1.5 if lower(productname)=="nortriptyline 30mg / fluphenazine 1.5mg tablets"
	}

*FLUVOXAMINE
*FUROSEMIDE
	if "`f'" == "furosemide_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 80 if lower(productname)=="amiloride 10mg / furosemide 80mg tablets"
		replace mg = 20 if lower(productname)=="amiloride 2.5mg / furosemide 20mg tablets"
		replace mg = 40 if lower(productname)=="amiloride 5mg / furosemide 40mg tablets"
		replace mg = 80 if lower(productname)=="co-amilofruse 10mg/80mg tablets"
		replace mg = 80 if lower(productname)=="co-amilofruse 10mg/80mg tablets (wockhardt uk ltd)"
		replace mg = 20 if lower(productname)=="co-amilofruse 2.5mg/20mg tablets"
		replace mg = 20 if lower(productname)=="co-amilofruse 2.5mg/20mg tablets (sandoz ltd)"
		replace mg = 20 if lower(productname)=="co-amilofruse 2.5mg/20mg tablets (teva uk ltd)"
		replace mg = 20 if lower(productname)=="co-amilofruse 2.5mg/20mg tablets (wockhardt uk ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg+40mg tablet (berk pharmaceuticals ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (a a h pharmaceuticals ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (actavis uk ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (mylan)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (sandoz ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (teva uk ltd)"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets (wockhardt uk ltd)"
		replace mg = 40 if lower(productname)=="diumide-k continus tablets (teofarma)"
		replace mg = 40 if lower(productname)=="froop co 5mg/40mg tablets (ashbourne pharmaceuticals ltd)"
		replace mg = 40 if lower(productname)=="fru-co 5mg/40mg tablets (teva uk ltd)"
		replace mg = 40 if lower(productname)=="frumil 40mg+5mg tablet (helios healthcare ltd)"
		replace mg = 40 if lower(productname)=="frumil 40mg/5mg tablets (sanofi)"
		replace mg = 40 if lower(productname)=="frumil 40mg/5mg tablets (sigma pharmaceuticals plc)"
		replace mg = 80 if lower(productname)=="frumil forte 10mg/80mg tablets (sanofi)"
		replace mg = 20 if lower(productname)=="frumil ls 20mg+2.5mg tablet (helios healthcare ltd)"
		replace mg = 20 if lower(productname)=="frumil ls 20mg/2.5mg tablets (sanofi)"
		replace mg = 40 if lower(productname)=="frusemek 40mg+5mg tablet (approved prescription services ltd)"
		replace mg = 40 if lower(productname)=="frusene 50mg/40mg tablets (orion pharma (uk) ltd)"
		replace mg = 20 if lower(productname)=="furosemide 20mg / potassium chloride 750mg (potassium 10mmol) modified-release tablets"
		replace mg = 40 if lower(productname)=="furosemide 40mg / potassium chloride 600mg (potassium 8mmol) modified-release tablets"
		replace mg = 20 if lower(productname)=="furosemide with amiloride 20mg+2.5mg tablet"
		replace mg = 40 if lower(productname)=="furosemide with amiloride 40mg+5mg tablet"
		replace mg = 80 if lower(productname)=="furosemide with amiloride 80mg+10mg tablet"
		replace mg = 40 if lower(productname)=="furosemide with triamterene 40mgwith50mg tablet"
		replace mg = 20 if lower(productname)=="lasikal modified-release tablets (borg medicare)"
		replace mg = 20 if lower(productname)=="lasilactone 20mg/50mg capsules (sanofi)"
		replace mg = 40 if lower(productname)=="lasoride 5mg/40mg tablets (sanofi)"
		replace mg = 20 if lower(productname)=="spironolactone 50mg / furosemide 20mg capsules"
		replace mg = 40 if lower(productname)=="triamterene 50mg / furosemide 40mg tablets"
	}

*HALOPERIDOL
*HYDRALAZINE
*HYDROCORTISONE
	if "`f'" == "hydrocortisone_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="actinac lotion (peckforton pharmaceuticals ltd)"
		drop if lower(productname)=="alphaderm 1%/10% cream (alliance pharmaceuticals ltd)"
		drop if lower(productname)=="alphosyl hc cream (glaxosmithkline consumer healthcare)"
		drop if lower(productname)=="alphosyl hc cream (stafford-miller ltd)"
		drop if lower(productname)=="anugesic hc cream (pfizer ltd)"
		replace mg = 5 if lower(productname)=="anugesic-hc suppositories (pfizer ltd)"
		drop if lower(productname)=="anusol hc ointment (church & dwight uk ltd)"
		replace mg = 5 if lower(productname)=="anusol hc suppositories (church & dwight uk ltd)"
		drop if lower(productname)=="anusol plus hc ointment (church & dwight uk ltd)"
		drop if lower(productname)=="anusol plus hc suppositories (church & dwight uk ltd)"
		drop if lower(productname)=="anusol soothing relief ointment (church & dwight uk ltd)"
		drop if lower(productname)=="anusol soothing relief suppositories (church & dwight uk ltd)"
		drop if lower(productname)=="benzyl benzoate with hydrocortisone and soothing agents suppository"
		drop if lower(productname)=="boots bite and sting relief hydrocortisone 1% cream (the boots company plc)"
		drop if lower(productname)=="boots derma care hydrocortisone 1% ointment (the boots company plc)"
		drop if lower(productname)=="calmurid hc cream (galderma (uk) ltd)"
		drop if lower(productname)=="canesten hc cream (bayer plc)"
		drop if lower(productname)=="canesten hc cream (de pharmaceuticals)"
		drop if lower(productname)=="canesten hc cream (lexon (uk) ltd)"
		drop if lower(productname)=="canesten hc cream (waymade healthcare plc)"
		drop if lower(productname)=="canesten hydrocortisone cream (bayer plc)"
		drop if lower(productname)=="chlorquinaldol 3% / hydrocortisone butyrate 0.1% cream"
		drop if lower(productname)=="chlorquinaldol 3% / hydrocortisone butyrate 0.1% ointment"
		drop if lower(productname)=="cinchocaine 0.5% / hydrocortisone 0.5% ointment"
		replace mg = 5 if lower(productname)=="cinchocaine 5mg / hydrocortisone 5mg suppositories"
		drop if lower(productname)=="clioquinol 3% / hydrocortisone 1% cream"
		drop if lower(productname)=="clioquinol 3% with hydrocortisone 1% cream"
		drop if lower(productname)=="clioquinol 3% with hydrocortisone 1% ointment"
		drop if lower(productname)=="clotrimazole 1% with hydrocortisone 1% cream"
		drop if lower(productname)=="coal tar with allantoin with hydrocortisone cream"
		drop if lower(productname)=="coal tar with hydrocortisone ointment"
		drop if lower(productname)=="cobadex 1% cream (actavis uk ltd)"
		drop if lower(productname)=="colifoam 10% aerosol (meda pharmaceuticals ltd)"
		drop if lower(productname)=="crotamiton 10% with hydrocortisone 0.25% cream"
		drop if lower(productname)=="daktacort 2%/1% cream (janssen-cilag ltd)"
		drop if lower(productname)=="daktacort 2%/1% cream (sigma pharmaceuticals plc)"
		drop if lower(productname)=="daktacort hydrocortisone cream (mcneil products ltd)"
		drop if lower(productname)=="daktacort ointment (janssen-cilag ltd)"
		drop if lower(productname)=="derma care hydrocortisone 1% cream (the boots company plc)"
		drop if lower(productname)=="dermacort hydrocortisone 0.1% cream (marlborough pharmaceuticals ltd)"
		drop if lower(productname)=="dioderm 0.1% cream (dermal laboratories ltd)"
		drop if lower(productname)=="econacort cream (bristol-myers squibb pharmaceuticals ltd)"
		drop if lower(productname)=="econazole 1% / hydrocortisone 1% cream"
		drop if lower(productname)=="econazole with hydrocortisone 1% with 1% cream"
		drop if lower(productname)=="efcortelan 0.5% cream (chemidex pharma ltd)"
		drop if lower(productname)=="efcortelan 0.5% ointment (chemidex pharma ltd)"
		drop if lower(productname)=="efcortelan 1% cream (chemidex pharma ltd)"
		drop if lower(productname)=="efcortelan 1% cream (glaxo laboratories ltd)"
		drop if lower(productname)=="efcortelan 1% ointment (chemidex pharma ltd)"
		drop if lower(productname)=="efcortelan 2.5% cream (glaxosmithkline uk ltd)"
		drop if lower(productname)=="efcortelan 2.5% ointment (chemidex pharma ltd)"
		drop if lower(productname)=="eurax hc cream (glaxosmithkline consumer healthcare)"
		drop if lower(productname)=="eurax hydrocortisone cream (novartis consumer health uk ltd)"
		drop if lower(productname)=="foam (stafford-miller ltd)"
		drop if lower(productname)=="fucidin h cream (leo pharma)"
		drop if lower(productname)=="fucidin h gel (leo pharma)"
		drop if lower(productname)=="fucidin h ointment (leo pharma)"
		drop if lower(productname)=="fusidic acid with hydrocortisone 2%with1% cream"
		drop if lower(productname)=="fusidic acid with hydrocortisone 2%with1% gel"
		drop if lower(productname)=="generic anusol hc ointment"
		replace mg = 5 if lower(productname)=="generic anusol hc suppositories"
		drop if lower(productname)=="generic timodine cream"
		drop if lower(productname)=="gentamicin 0.3% / hydrocortisone acetate 1% ear drops"
		drop if lower(productname)=="gentamicin 0.3% / hydrocortisone acetate 1% ear drops (alliance healthcare (distribution) ltd)"
		drop if lower(productname)=="gentamicin with hydrocortisone acetate cream"
		drop if lower(productname)=="gentisone hc ear drops (amco)"
		drop if lower(productname)=="germoloids hc spray (bayer plc)"
		drop if lower(productname)=="gregoderm ointment (unigreg ltd)"
		drop if lower(productname)=="hc45 hydrocortisone 1% cream (reckitt benckiser healthcare (uk) ltd)"
		drop if lower(productname)=="hydrocal 1% cream (bioglan laboratories ltd)"
		drop if lower(productname)=="hydrocortisone 0.1% cream"
		drop if lower(productname)=="hydrocortisone 0.1% topical emulsion"
		drop if lower(productname)=="hydrocortisone 0.25% / crotamiton 10% cream"
		drop if lower(productname)=="hydrocortisone 0.5% cream"
		drop if lower(productname)=="hydrocortisone 0.5% cream (actavis uk ltd)"
		drop if lower(productname)=="hydrocortisone 0.5% eye ointment (martindale pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 0.5% ointment"
		drop if lower(productname)=="hydrocortisone 0.5% ointment (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 0.5% ointment (actavis uk ltd)"
		drop if lower(productname)=="hydrocortisone 0.50% cream (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone 0.50% ointment (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone 1% / clioquinol 3% ointment"
		drop if lower(productname)=="hydrocortisone 1% / clotrimazole 1% cream"
		drop if lower(productname)=="hydrocortisone 1% / miconazole 2% cream"
		drop if lower(productname)=="hydrocortisone 1% / miconazole 2% ointment"
		drop if lower(productname)=="hydrocortisone 1% / neomycin 0.5% cream"
		drop if lower(productname)=="hydrocortisone 1% / potassium hydroxyquinoline sulfate 0.5% cream"
		drop if lower(productname)=="hydrocortisone 1% / pramocaine 1% foam enema"
		drop if lower(productname)=="hydrocortisone 1% / urea 10% cream"
		drop if lower(productname)=="hydrocortisone 1% cream"
		drop if lower(productname)=="hydrocortisone 1% cream (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 1% cream (actavis uk ltd)"
		drop if lower(productname)=="hydrocortisone 1% cream (pinewood healthcare)"
		drop if lower(productname)=="hydrocortisone 1% cream (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone 1% eye ointment"
		drop if lower(productname)=="hydrocortisone 1% eye ointment (c p pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 1% lotion"
		drop if lower(productname)=="hydrocortisone 1% ointment"
		drop if lower(productname)=="hydrocortisone 1% ointment (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 1% ointment (actavis uk ltd)"
		drop if lower(productname)=="hydrocortisone 1% ointment (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone 1.5% / neomycin 0.5% ear/eye drops"
		drop if lower(productname)=="hydrocortisone 10% foam aerosol enema"
		drop if lower(productname)=="hydrocortisone 2.5% cream"
		drop if lower(productname)=="hydrocortisone 2.5% cream (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="hydrocortisone 2.5% cream (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone 2.5% eye ointment"
		drop if lower(productname)=="hydrocortisone 2.5% ointment"
		drop if lower(productname)=="hydrocortisone 2.5% ointment (essential generics ltd)"
		drop if lower(productname)=="hydrocortisone 2.5% ointment (teva uk ltd)"
		drop if lower(productname)=="hydrocortisone acetate 0.5% eye ointment"
		drop if lower(productname)=="hydrocortisone acetate 1% / fusidic acid 2% cream"
		drop if lower(productname)=="hydrocortisone acetate 1% / sodium fusidate 2% ointment"
		drop if lower(productname)=="hydrocortisone acetate 1% cream"
		drop if lower(productname)=="hydrocortisone acetate 1% eye drops"
		drop if lower(productname)=="hydrocortisone acetate 1% ointment"
		drop if lower(productname)=="hydrocortisone acetate and pramocaine hc 1% with 1% cream"
		drop if lower(productname)=="hydrocortisone acetate with neomycin sulphate 1.5% with 0.5% ear drops"
		drop if lower(productname)=="hydrocortisone bite and sting relief 1% cream (galpharm international ltd)"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% cream"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% ointment"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% scalp lotion"
		replace mg = 1 if lower(productname)=="hydrocortisone powder"
		drop if lower(productname)=="hydrocortisone sodium phosphate 3.35mg/ml eye drops 0.4ml unit dose preservative free"
		drop if lower(productname)=="hydrocortisone with benzyl benzoate and soothing agents cream"
		drop if lower(productname)=="hydrocortisone with benzyl benzoate and soothing agents ointment"
		drop if lower(productname)=="hydrocortisone with benzyl benzoate and soothing agents suppository"
		drop if lower(productname)=="hydrocortisone with fusidic acid 1% with 2% gel"
		drop if lower(productname)=="hydrocortisone with neomycin 1%+0.5% cream"
		drop if lower(productname)=="hydrocortisone with neomycin 1%+0.5% eye drops"
		drop if lower(productname)=="hydrocortisone with neomycin 1%+0.5% ointment"
		drop if lower(productname)=="hydrocortisone with neomycin nystatin and polymyxin ointment"
		drop if lower(productname)=="hydrocortisone with nystatin and chlorhexidine cream"
		drop if lower(productname)=="hydrocortisone with nystatin and chlorhexidine ointment"
		drop if lower(productname)=="hydrocortisone with nystatin and oxytetracycline cream"
		drop if lower(productname)=="hydrocortisone with nystatin dimeticone and benzalkonium chloride cream"
		drop if lower(productname)=="hydrocortisone with oxytetracycline ointment"
		drop if lower(productname)=="hydrocortisone with sodium fusidate 1%with2% ointment"
		drop if lower(productname)=="hydrocortisone with urea and lactic acid cream"
		drop if lower(productname)=="hydrocortisyl 1%w/w cream (hoechst marion roussel)"
		drop if lower(productname)=="hydromol hc intensive cream (alliance pharmaceuticals ltd)"
		drop if lower(productname)=="lidocaine 1% / hydrocortisone 0.2% spray"
		drop if lower(productname)=="lidocaine 5% / hydrocortisone acetate 0.275% ointment"
		drop if lower(productname)=="lidocaine with hydrocortisone acetate 5% + 0.275% suppository"
		drop if lower(productname)=="locoid 0.1% cream (leo pharma)"
		drop if lower(productname)=="locoid 0.1% lipocream (leo pharma)"
		drop if lower(productname)=="locoid 0.1% ointment (leo pharma)"
		drop if lower(productname)=="locoid 0.1% scalp lotion (leo pharma)"
		drop if lower(productname)=="locoid 0.1% scalp lotion (mawdsley-brooks & company ltd)"
		drop if lower(productname)=="locoid c cream (astellas pharma ltd)"
		drop if lower(productname)=="locoid c ointment (astellas pharma ltd)"
		drop if lower(productname)=="locoid crelo 0.1% topical emulsion (leo pharma)"
		drop if lower(productname)=="miconazole with hydrocortisone 2% with 1% cream"
		drop if lower(productname)=="miconazole with hydrocortisone 2% with 1% ointment"
		drop if lower(productname)=="mildison lipocream 1% cream (leo pharma)"
		drop if lower(productname)=="neo-cortef ear drops (dominion pharma)"
		drop if lower(productname)=="neo-cortef ear drops (pliva pharma ltd)"
		drop if lower(productname)=="neo-cortef ear/eye drops solution (dominion pharma)"
		drop if lower(productname)=="neo-cortef eye drops (dominion pharma)"
		drop if lower(productname)=="neo-cortef eye drops (pliva pharma ltd)"
		drop if lower(productname)=="neo-cortef eye ointment (dominion pharma)"
		drop if lower(productname)=="neo-cortef eye ointment (pliva pharma ltd)"
		drop if lower(productname)=="neomycin sulphate with hydrocortisone 0.5% + 1.5% ear drops"
		drop if lower(productname)=="neomycin sulphate with hydrocortisone eye ointment"
		drop if lower(productname)=="neomycin sulphate with polymixin and hydrocortisone ear drops"
		drop if lower(productname)=="nystaform hc cream (typharm ltd)"
		drop if lower(productname)=="nystaform hc ointment (typharm ltd)"
		drop if lower(productname)=="nystatin 100,000units/g / chlorhexidine acetate 1% / hydrocortisone 1% ointment"
		drop if lower(productname)=="nystatin 100,000units/g / chlorhexidine hydrochloride 1% / hydrocortisone 0.5% cream"
		drop if lower(productname)=="nystatin 100,000units/g / chlorhexidine hydrochloride 1% / hydrocortisone 0.5% cream (a a h pharmaceuticals ltd)"
		drop if lower(productname)=="nystatin with hydrocortisone and chlorhexidine cream"
		drop if lower(productname)=="nystatin with hydrocortisone and chlorhexidine ointment"
		drop if lower(productname)=="otosporin ear drops (de pharmaceuticals)"
		drop if lower(productname)=="otosporin ear drops (mawdsley-brooks & company ltd)"
		drop if lower(productname)=="otosporin ear drops (phoenix labs ltd)"
		drop if lower(productname)=="otosporin ear drops (stephar (u.k.) ltd)"
		drop if lower(productname)=="oxytetracycline 3% / hydrocortisone 1% ointment"
		drop if lower(productname)=="oxytetracycline with hydrocortisone & nystatin cream"
		drop if lower(productname)=="perinal spray (dermal laboratories ltd)"
		drop if lower(productname)=="pigmanorm cream (louis widmer)"
		drop if lower(productname)=="proctofoam hc foam enema (meda pharmaceuticals ltd)"
		drop if lower(productname)=="proctosedyl ointment (de pharmaceuticals)"
		drop if lower(productname)=="proctosedyl ointment (sanofi)"
		replace mg = 5 if lower(productname)=="proctosedyl suppositories (sanofi)"
		drop if lower(productname)=="quinocort cream (quinoderm ltd)"
		drop if lower(productname)=="softacort 3.35mg/ml eye drops 0.4ml unit dose (thea pharmaceuticals ltd)"
		drop if lower(productname)=="tarcortin cream (stafford-miller ltd)"
		drop if lower(productname)=="terra-cortril nystatin cream (pfizer ltd)"
		drop if lower(productname)=="terra-cortril ointment (intrapharm laboratories ltd)"
		drop if lower(productname)=="terra-cortril ointment (pfizer ltd)"
		drop if lower(productname)=="timodine cream (alliance pharmaceuticals ltd)"
		drop if lower(productname)=="tretinoin with hydrocortisone and hydroquinone 0.1% + 1% + 5% cream"
		drop if lower(productname)=="uniroid hc ointment (chemidex pharma ltd)"
		replace mg = 5 if lower(productname)=="uniroid hc suppositories (chemidex pharma ltd)"
		drop if lower(productname)=="urea with hydrocortisone and lactic acid cream"
		drop if lower(productname)=="vioform-hydrocortisone cream (novartis consumer health uk ltd)"
		drop if lower(productname)=="vioform-hydrocortisone ointment (novartis consumer health uk ltd)"
		drop if lower(productname)=="xyloproct 5%/0.275% ointment (aspen pharma trading ltd)"
		replace mg = 5 if lower(productname)=="xyloproct suppository (astrazeneca uk ltd)"
	}

*HYDROXYZINE
*IMPRAMINE
*ISOSORBIDE
	if "`f'" == "isosorbide_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="angeze 10 tablets (opus pharmaceuticals ltd)"
		replace mg = 20 if lower(productname)=="angeze 20 tablets (opus pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="aspirin 150mg / isosorbide mononitrate 60mg modified-release tablets"
		replace mg = 60 if lower(productname)=="aspirin 75mg / isosorbide mononitrate 60mg modified-release tablets"
		replace mg = 20 if lower(productname)=="cedocard retard 20 tablets (pfizer ltd)"
		replace mg = 40 if lower(productname)=="cedocard retard 40 tablets (pfizer ltd)"
		replace mg = 60 if lower(productname)=="chemydur 60xl tablets (amco)"
		replace mg = 10 if lower(productname)=="cibral 10 tablets (ranbaxy (uk) ltd)"
		replace mg = 20 if lower(productname)=="cibral 20 tablets (ranbaxy (uk) ltd)"
		replace mg = 40 if lower(productname)=="cibral 40 tablets (ranbaxy (uk) ltd)"
		replace mg = 60 if lower(productname)=="cibral xl 60 tablets (ranbaxy (uk) ltd)"
		replace mg = 25 if lower(productname)=="dynamin xl25 capsules (teva uk ltd)"
		replace mg = 10 if lower(productname)=="elantan 10 tablets (ucb pharma ltd)"
		replace mg = 20 if lower(productname)=="elantan 20 tablets (ucb pharma ltd)"
		replace mg = 40 if lower(productname)=="elantan 40 tablets (ucb pharma ltd)"
		replace mg = 25 if lower(productname)=="elantan la25 capsules (aspire pharma ltd)"
		replace mg = 50 if lower(productname)=="elantan la50 capsules (aspire pharma ltd)"
		replace mg = 40 if lower(productname)=="eumon 40 xl tablets (tillomed laboratories ltd)"
		replace mg = 60 if lower(productname)=="eumon 60 xl tablets (tillomed laboratories ltd)"
		replace mg = 60 if lower(productname)=="imazin xl forte tablets (napp pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="imazin xl tablets (napp pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="isib 60xl tablets (alliance pharmaceuticals ltd)"
		replace mg = 10 if lower(productname)=="ismo 10 tablets (intrapharm laboratories ltd)"
		replace mg = 10 if lower(productname)=="ismo 10- tablet (roche products ltd)"
		replace mg = 20 if lower(productname)=="ismo 20 tablets (intrapharm laboratories ltd)"
		replace mg = 20 if lower(productname)=="ismo 20- tablet (roche products ltd)"
		replace mg = 40 if lower(productname)=="ismo 40 tablets (roche products ltd)"
		replace mg = 25 if lower(productname)=="isodur 25xl capsules (galen ltd)"
		replace mg = 50 if lower(productname)=="isodur 50xl capsules (galen ltd)"
		replace mg = 20 if lower(productname)=="isoket retard 20 tablets (aspire pharma ltd)"
		replace mg = 40 if lower(productname)=="isoket retard 40 tablets (aspire pharma ltd)"
		replace mg = 25 if lower(productname)=="isotard 25xl tablets (kyowa kirin ltd)"
		replace mg = 40 if lower(productname)=="isotard 40xl tablets (kyowa kirin ltd)"
		replace mg = 50 if lower(productname)=="isotard 50xl tablets (kyowa kirin ltd)"
		replace mg = 60 if lower(productname)=="isotard 60xl tablets (kyowa kirin ltd)"
		replace mg = 50 if lower(productname)=="mcr-50 modified-release capsules (pfizer ltd)"
		replace mg = 60 if lower(productname)=="modisal 60 xl tablets (sandoz ltd)"
		replace mg = 25 if lower(productname)=="modisal la25 capsules (sandoz ltd)"
		replace mg = 50 if lower(productname)=="modisal la50 capsules (sandoz ltd)"
		replace mg = 60 if lower(productname)=="monigen xl 60 tablets (mylan)"
		replace mg = 10 if lower(productname)=="mono-cedocard -10 tablet (pharmacia ltd)"
		replace mg = 20 if lower(productname)=="mono-cedocard -20 tablet (pharmacia ltd)"
		replace mg = 40 if lower(productname)=="mono-cedocard -40 tablet (pharmacia ltd)"
		replace mg = 60 if lower(productname)=="monosorb xl 60 tablets (almus pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="monosorb xl 60 tablets (dexcel-pharma ltd)"
		replace mg = 60 if lower(productname)=="monosorb xl 60 tablets (kent pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="monosorb xl 60 tablets (teva uk ltd)"
		replace mg = 60 if lower(productname)=="slomon xl 60 tablets (zurich pharmaceuticals)"
		replace mg = 20 if lower(productname)=="sorbid-20 sa capsules (astrazeneca uk ltd)"
		replace mg = 40 if lower(productname)=="sorbid-40 sa capsules (astrazeneca uk ltd)"
		replace mg = 60 if lower(productname)=="xismox xl 60 tablets (thornton & ross ltd)"
		replace mg = 40 if lower(productname)=="zemon 40 xl tablets (kent pharmaceuticals ltd)"
		replace mg = 60 if lower(productname)=="zemon 60 xl tablets (fannin uk ltd)"
		replace mg = 60 if lower(productname)=="tardisc xl 60 tablets (discovery pharmaceuticals)"
	}

*LEVOCETRIZINE
*LOPERAMIDE
	if "`f'" == "loperamide_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2 if lower(productname)=="imodium plus caplets (mcneil products ltd)"
		replace mg = 2 if lower(productname)=="imodium plus chewable tablets (mcneil products ltd)"
		replace mg = 2 if lower(productname)=="imodium plus comfort tablets (mcneil products ltd)"
		replace mg = 2 if lower(productname)=="loperamide and oral rehydration salts capsule and sachets"
		replace mg = 2 if lower(productname)=="simeticone 125mg / loperamide 2mg chewable tablets"
		replace mg = 2 if lower(productname)=="simeticone 125mg with loperamide 2mg chewable tablet"
	}

*LORATIDINE
	if "`f'" == "loratadine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="non-drowsy allergy relief tablet (a a h pharmaceuticals ltd)"
	}

*LOXAPINE
*MEPERIDINE/PETHIDINE
	if "`f'" == "meperidine___pethidine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules (martindale pharmaceuticals ltd)"
		replace ml = 1 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules (martindale pharmaceuticals ltd)"
		replace mg = 100 if lower(productname)=="pethidine 100mg/2ml / promethazine 50mg/2ml solution for injection ampoules"
		replace ml = 2 if lower(productname)=="pethidine 100mg/2ml / promethazine 50mg/2ml solution for injection ampoules"
	}

*METHOCARBAMOL
	if "`f'" == "methocarbamol_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 750 if lower(productname)=="robaxin 750 tablets (almirall ltd)"
	}

*METHORIMEPRAZINE
*METOCLOPRAMIDE
	if "`f'" == "metoclopramide_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="aspirin 900mg / metoclopramide 10mg oral powder sachets sugar free"
		replace mg = 5 if lower(productname)=="metoclopramide with paracetamol 5mg + 500mg sachets"
		replace mg = 5 if lower(productname)=="metoclopramide with paracetamol 5mg + 500mg tablet"
		replace mg = 10 if lower(productname)=="migramax oral powder sachets (zentiva)"
		replace mg = 5 if lower(productname)=="migravess 5mg+325mg effervescent tablet (bayer plc)"
		replace mg = 5 if lower(productname)=="paracetamol 500mg / metoclopramide 5mg effervescent powder sachets sugar free"
		replace mg = 5 if lower(productname)=="paracetamol 500mg / metoclopramide 5mg tablets"
		replace mg = 5 if lower(productname)=="paramax sachets (zentiva)"
		replace mg = 5 if lower(productname)=="paramax tablets (zentiva)"
	}

*METOPROLOL
	if "`f'" == "metoprolol_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="co-betaloc sa tablets (pfizer ltd)"
		replace mg = 100 if lower(productname)=="co-betaloc tablets (pfizer ltd)"
		replace mg = 200 if lower(productname)=="metoprolol 200mg modified-release / hydrochlorothiazide 25mg tablets"
	}

*MIRTAZAPINE
*MORPHINE
	if "`f'" == "morphine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="cyclimorph 10 solution for injection 1ml ampoules (amco)"
		replace ml = 1 if lower(productname)=="cyclimorph 10 solution for injection 1ml ampoules (amco)"
		replace mg = 15 if lower(productname)=="cyclimorph 15 solution for injection 1ml ampoules (amco)"
		replace ml = 1 if lower(productname)=="cyclimorph 15 solution for injection 1ml ampoules (amco)"
		replace mg = 10 if lower(productname)=="cyclizine tartrate with morphine tartrate 50mg+10mg/ml injection"
		replace ml = 1 if lower(productname)=="cyclizine tartrate with morphine tartrate 50mg+10mg/ml injection"
		replace mg = 15 if lower(productname)=="cyclizine tartrate with morphine tartrate 50mg+15mg/ml injection"
		replace ml = 1 if lower(productname)=="cyclizine tartrate with morphine tartrate 50mg+15mg/ml injection"
		replace mg = 0.395 if lower(productname)=="diocalm dual action chewable tablets (ssl international plc)"
		replace mg = 1 if lower(productname)=="ipecacuanha and morphine mixture"
		replace mg = 0.2 if lower(productname)=="j collis browne's mixture (thornton & ross ltd)"
		replace ml = 1 if lower(productname)=="j collis browne's mixture (thornton & ross ltd)"
		replace mg = 0.35 if lower(productname)=="j collis browne's tablets (thornton & ross ltd)"
		replace mg = 91.6 if lower(productname)=="kaolin and morphine mixture"
		replace ml = 1000 if lower(productname)=="kaolin and morphine mixture"
		replace mg = 91.6 if lower(productname)=="kaolin and morphine mixture (thornton & ross ltd)"
		replace ml = 1000 if lower(productname)=="kaolin and morphine mixture (thornton & ross ltd)"
		replace mg = 1 if lower(productname)=="morphine 1mg/5ml / peppermint oil 1.5microlitres/5ml oral solution"
		replace ml = 5 if lower(productname)=="morphine 1mg/5ml / peppermint oil 1.5microlitres/5ml oral solution"
		replace mg = 0.395 if lower(productname)=="morphine hcl and activated attapulgite and attapulgite tablet"
		replace mg = 1 if lower(productname)=="morphine hydrochloride powder"
		replace ml = 1 if lower(productname)=="morphine hydrochloride powder"
		replace mg = 10 if lower(productname)=="morphine sulphate and atropine 10mg + 600microgram/ml injection"
		replace ml = 1 if lower(productname)=="morphine sulphate and atropine 10mg + 600microgram/ml injection"
		replace mg = 5 if lower(productname)=="morphine sulphate crystals"
		replace mg = 10 if lower(productname)=="morphine tartrate 10mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace ml = 1 if lower(productname)=="morphine tartrate 10mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace mg = 15 if lower(productname)=="morphine tartrate 15mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace ml = 1 if lower(productname)=="morphine tartrate 15mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace mg = 1 if lower(productname)=="morphine with ipecacuanha mixture"
		replace mg = 0.25 if lower(productname)=="opazimes chewable tablets (strides shasun (uk) ltd)"
	}

*NEFOPAM
*NIFEDIPINE
	if "`f'" == "nifedipine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 30 if lower(productname)=="adalat la 30 tablets (mawdsley-brooks & company ltd"
		replace mg = 60 if lower(productname)=="adalat la 60 tablets (necessity supplies ltd)"
		replace mg = 10 if lower(productname)=="adipine mr 10 tablets (chiesi ltd)"
		replace mg = 20 if lower(productname)=="adipine mr 20 tablets (chiesi ltd)"
		replace mg = 10 if lower(productname)=="angiopine 10 capsules (ashbourne pharmaceuticals ltd)"
		replace mg = 20 if lower(productname)=="atenolol 50mg / nifedipine 20mg modified-release capsules"
		replace mg = 20 if lower(productname)=="beta-adalat modified-release capsules (bayer plc)"
		replace mg = 10 if lower(productname)=="calchan mr 10 tablets (ranbaxy (uk) ltd)"
		replace mg = 20 if lower(productname)=="calchan mr 20 tablets (ranbaxy (uk) ltd)"
		replace mg = 40 if lower(productname)=="fortipine la 40 tablets (amco)"
		replace mg = 20 if lower(productname)=="hypolar retard 20 tablets (sandoz ltd)"
		replace mg = 20 if lower(productname)=="nifedipine with atenolol 20mg + 50mg capsule"
		replace mg = 10 if lower(productname)=="nifedipress mr 10 tablets (dexcel-pharma ltd)"
		replace mg = 10 if lower(productname)=="nifedipress mr 10 tablets (teva uk ltd)"
		replace mg = 20 if lower(productname)=="nifedipress mr 20 tablets (actavis uk ltd)"
		replace mg = 20 if lower(productname)=="nifedipress mr 20 tablets (dexcel-pharma ltd)"
		replace mg = 20 if lower(productname)=="nifedipress mr 20 tablets (teva uk ltd)"
		replace mg = 60 if lower(productname)=="slofedipine xl 60 tablets (zentiva)"
		replace mg = 20 if lower(productname)=="tenif 50mg/20mg modified-release capsules (astrazeneca uk ltd)"
		replace mg = 10 if lower(productname)=="tensipine mr 10 tablets (thornton & ross ltd)"
		replace mg = 20 if lower(productname)=="tensipine mr 20 tablets (thornton & ross ltd)"
		replace mg = 20 if lower(productname)=="valni 20 retard tablets (tillomed laboratories ltd)"
	}

*NORTIPTYLINE	
	if "`f'" == "nortriptyline_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="fluphenazine with nortriptyline 500microgramswith10mg tablet"
		replace mg = 30 if lower(productname)=="motipress tablets (sanofi-synthelabo ltd)"
		replace mg = 10 if lower(productname)=="motival 10mg/500microgram tablets (sanofi)"
		replace mg = 10 if lower(productname)=="nortriptyline 10mg / fluphenazine 500microgram tablets"
		replace mg = 30 if lower(productname)=="nortriptyline 30mg / fluphenazine 1.5mg tablets"
	}

*OLANZAPINE
*ORPHENADRINE
*OXCARBAZEPINE
*OXYBUTYNIN (transdermal are per 24h)
*PALIPERIDONE
*PAROXETINE
*PERPHENAZINE
	if "`f'" == "perphenazine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2 if lower(productname)=="amitriptyline 10mg / perphenazine 2mg tablets"
		replace mg = 2 if lower(productname)=="amitriptyline 25mg / perphenazine 2mg tablets"
		replace mg = 2 if lower(productname)=="perphenazine 2mg with amitriptyline 10mg tablet"
		replace mg = 2 if lower(productname)=="perphenazine 2mg with amitriptyline 25mg tablet"
		replace mg = 2 if lower(productname)=="triptafen m 2mg+10mg tablet (goldshield pharmaceuticals ltd)"
		replace mg = 2 if lower(productname)=="triptafen tablets (amco)"
		replace mg = 2 if lower(productname)=="triptafen-m tablets (mercury pharma group ltd)"
	}

*PIMOZIDE
*PRAMIPREXOLE
*PREDNISOLONE
*PROCHLORPERAZINE
*PROMETHAZINE
	if "`f'" == "promethazine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 20 if lower(productname)=="night nurse capsules (glaxosmithkline consumer healthcare)"
		replace mg = 20 if lower(productname)=="night nurse hot lemon menthol oral powder sachets (glaxosmithkline consumer healthcare)"
		replace mg = 1 if lower(productname)=="night nurse oral solution (glaxosmithkline consumer healthcare)"
		replace ml = 1 if lower(productname)=="night nurse oral solution (glaxosmithkline consumer healthcare)"
		replace mg = 25 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules (martindale pharmaceuticals ltd)"
		replace ml = 1 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules (martindale pharmaceuticals ltd)"
		replace mg = 1.5 if lower(productname)=="pholcodine 1.5mg/5ml / promethazine 1.5mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pholcodine 1.5mg/5ml / promethazine 1.5mg/5ml oral solution sugar free"
	}

*PROPANTHELINE
*PROPIVERINE
*PSEUDOEPHEDRINE
	if "`f'" == "pseudoephedrine_hydrochloride___triprolidine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 30 if lower(productname)=="actifed multi-action chesty cough oral solution (pfizer consumer healthcare ltd)"
		replace ml = 5 if lower(productname)=="actifed multi-action chesty cough oral solution (pfizer consumer healthcare ltd)"
		replace mg = 30 if lower(productname)=="actifed multi-action dry cough oral solution (pfizer consumer healthcare ltd)"
		replace ml = 5 if lower(productname)=="actifed multi-action dry cough oral solution (pfizer consumer healthcare ltd)"
		replace mg = 6 if lower(productname)=="adult meltus chesty cough with decongestant oral solution (ssl international plc)"
		replace ml = 1 if lower(productname)=="adult meltus chesty cough with decongestant oral solution (ssl international plc)"
		replace mg = 2 if lower(productname)=="adult meltus for dry coughs with congestion oral suspension (ssl international plc)"
		replace ml = 1 if lower(productname)=="adult meltus for dry coughs with congestion oral suspension (ssl international plc)"
		replace mg = 60 if lower(productname)=="benadryl allergy relief plus decongestant capsules (mcneil products ltd)"
		replace mg = 4.5 if lower(productname)=="benylin cough & congestion oral solution (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="benylin cough & congestion oral solution (mcneil products ltd)"
		replace mg = 30 if lower(productname)=="contac non drowsy dual relief tablets (omega pharma ltd)"
		replace mg = 30 if lower(productname)=="day nurse capsules (glaxosmithkline consumer healthcare)"
		replace mg = 33.33 if lower(productname)=="day nurse oral solution (glaxosmithkline consumer healthcare)"
		replace ml = 1 if lower(productname)=="day nurse oral solution (glaxosmithkline consumer healthcare)"
		replace mg = 10 if lower(productname)=="dextromethorphan 10mg/5ml / pseudoephedrine 10mg/5ml oral suspension sugar free"
		replace ml = 5 if lower(productname)=="dextromethorphan 10mg/5ml / pseudoephedrine 10mg/5ml oral suspension sugar free"
		replace mg = 6 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace ml = 1 if lower(productname)=="dimotane co oral solution sugar free (wyeth consumer healthcare)"
		replace mg = 6 if lower(productname)=="dimotane expectorant oral solution (wyeth consumer healthcare)"
		replace ml = 1 if lower(productname)=="dimotane expectorant oral solution (wyeth consumer healthcare)"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution (mercury pharma group ltd)"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution (mercury pharma group ltd)"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution (wyeth pharmaceuticals)"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution (wyeth pharmaceuticals)"
		replace mg = 3 if lower(productname)=="dimotane plus paediatric elixir (mercury pharma group ltd)"
		replace ml = 1 if lower(productname)=="dimotane plus paediatric elixir (mercury pharma group ltd)"
		replace mg = 6 if lower(productname)=="expectorant and decongestant cough oral solution (a a h pharmaceuticals ltd)"
		replace ml = 1 if lower(productname)=="expectorant and decongestant cough oral solution (a a h pharmaceuticals ltd)"
		replace mg = 6 if lower(productname)=="galpseud plus linctus (thornton & ross ltd)"
		replace ml = 1 if lower(productname)=="galpseud plus linctus (thornton & ross ltd)"
		replace mg = 30 if lower(productname)=="guaifenesin 100mg/5ml / pseudoephedrine 30mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="guaifenesin 100mg/5ml / pseudoephedrine 30mg/5ml oral solution"
		replace mg = 15 if lower(productname)=="ibuprofen 100mg/5ml / pseudoephedrine 15mg/5ml oral suspension sugar free"
		replace ml = 5 if lower(productname)=="ibuprofen 100mg/5ml / pseudoephedrine 15mg/5ml oral suspension sugar free"
		replace mg = 30 if lower(productname)=="ibuprofen 200mg / pseudoephedrine hydrochloride 30mg tablets"
		replace mg = 60 if lower(productname)=="ibuprofen with pseudoephedrine hc 400mg + 60mg liquid"
		replace mg = 60 if lower(productname)=="lemsip max flu lemon oral powder sachets (reckitt benckiser healthcare (uk) ltd)"
		replace mg = 30 if lower(productname)=="multi-action actifed chesty coughs oral solution (mcneil products ltd)"
		replace ml = 5 if lower(productname)=="multi-action actifed chesty coughs oral solution (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="multi-action actifed dry coughs liquid (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="multi-action actifed dry coughs liquid (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="multi-action actifed syrup (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="multi-action actifed syrup (mcneil products ltd)"
		replace mg = 30 if lower(productname)=="nurofen cold and flu tablets (reckitt benckiser healthcare (uk) ltd)"
		replace mg = 60 if lower(productname)=="otrivine mu-cron tablets (novartis consumer health uk ltd)"
		replace mg = 30 if lower(productname)=="paracetamol 500mg / pseudoephedrine hydrochloride 30mg tablets"
		replace mg = 60 if lower(productname)=="paracetamol 500mg / pseudoephedrine hydrochloride 60mg tablets"
		replace mg = 10 if lower(productname)=="pseudoephedrine 10mg/5ml / dextromethorphan 3.5mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 10mg/5ml / dextromethorphan 3.5mg/5ml oral solution sugar free"
		replace mg = 15 if lower(productname)=="pseudoephedrine 15mg/5ml / brompheniramine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 15mg/5ml / brompheniramine 2mg/5ml oral solution sugar free"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg with ibuprofen 200mg tablet"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / brompheniramine 4mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / brompheniramine 4mg/5ml oral solution sugar free"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / dextromethorphan 10mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / dextromethorphan 10mg/5ml oral solution"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / triprolidine 1.25mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / triprolidine 1.25mg/5ml oral solution"
		replace mg = 60 if lower(productname)=="pseudoephedrine 60mg / acrivastine 8mg capsules"
		replace mg = 60 if lower(productname)=="pseudoephedrine 60mg with paracetamol 500mg tablet"
		replace mg = . if lower(productname)=="pseudoephedrine expectorant"
		replace mg = 60 if lower(productname)=="pseudoephedrine hydrochloride 60mg / triprolidine 2.5mg tablets"
		replace mg = 6 if lower(productname)=="pseudoephedrine with brompheniramine & codeine phosphate oral solution"
		replace ml = 1 if lower(productname)=="pseudoephedrine with brompheniramine & codeine phosphate oral solution"
		replace mg = 8 if lower(productname)=="pseudoephedrine with chlorphenamine & pholcodine oral solution"
		replace ml = 1 if lower(productname)=="pseudoephedrine with chlorphenamine & pholcodine oral solution"
		replace mg = 4.5 if lower(productname)=="pseudoephedrine with dextromethorphan diphenhydramine & menthol oral solution"
		replace ml = 1 if lower(productname)=="pseudoephedrine with dextromethorphan diphenhydramine & menthol oral solution"
		replace mg = 6 if lower(productname)=="robitussin chesty cough with congestion liquid (pfizer consumer healthcare ltd)"
		replace ml = 1 if lower(productname)=="robitussin chesty cough with congestion liquid (pfizer consumer healthcare ltd)"
		replace mg = 30 if lower(productname)=="sinutab non-drowsy tablets (mcneil products ltd)"
		replace mg = 120 if lower(productname)=="sudafed 12 hour decongestant modified-release tablet (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="sudafed chesty coughs with decongestant liquid (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="sudafed chesty coughs with decongestant liquid (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="sudafed decongestant liquid (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="sudafed decongestant liquid (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="sudafed dry coughs with decongestant liquid (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="sudafed dry coughs with decongestant liquid (mcneil products ltd)"
		replace mg = 60 if lower(productname)=="sudafed non-drowsy congestion cold and flu tablets (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="sudafed non-drowsy oral solution (mcneil products ltd)"
		replace ml = 1 if lower(productname)=="sudafed non-drowsy oral solution (mcneil products ltd)"
		replace mg = 60 if lower(productname)=="sudafed plus 60mg/2.5mg tablets (mcneil products ltd)"
		replace mg = 6 if lower(productname)=="sudafed plus syrup (pfizer consumer healthcare ltd)"
		replace ml = 1 if lower(productname)=="sudafed plus syrup (pfizer consumer healthcare ltd)"
		replace mg = 30 if lower(productname)=="sudafed sinus pressure & pain tablets (mcneil products ltd)"
		replace mg = 4.5 if lower(productname)=="tixycolds syrup sugar free (novartis consumer health uk ltd)"
		replace ml = 1 if lower(productname)=="tixycolds syrup sugar free (novartis consumer health uk ltd)"
		replace mg = 30 if lower(productname)=="triprolidine hcl with pseudoephedrine and dextromethorphan linctus"
		replace ml = 5 if lower(productname)=="triprolidine hcl with pseudoephedrine and dextromethorphan linctus"
	}

*QUETIAPINE
	if "`f'" == "quetiapine_fumarate_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="quetiapine starter pack"
	}

*QUINIDINE
*RANITIDINE
	if "`f'" == "ranitidine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 150 if lower(productname)=="raciran 150 tablets (opus pharmaceuticals ltd)"
		replace mg = 300 if lower(productname)=="rantec 300 tablets (teva uk ltd)"
		replace mg = 150 if lower(productname)=="zaedoc 150 tablets (ashbourne pharmaceuticals ltd)"
		replace mg = 75 if lower(productname)=="zantac 75 dissolve tablets (glaxosmithkline consumer healthcare)"
		replace mg = 75 if lower(productname)=="zantac 75 relief dissolve tablets (omega pharma ltd)"
		replace mg = 75 if lower(productname)=="zantac 75 relief tablets (omega pharma ltd)"
		replace mg = 75 if lower(productname)=="zantac 75 tablets (omega pharma ltd)"
	}

*RISPERIDONE
*SCOPOLAMINE (transdermal issue)
	if "`f'" == "scopolamine_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.33 if lower(productname)=="hyoscine 1mg/72hours transdermal patches"
		replace mg = 0.5 if lower(productname)=="scopoderm 1.5mg patches (glaxosmithkline consumer healthcare)"
		replace mg = 0.5 if lower(productname)=="scopoderm tts 1.5mg patches (novartis consumer health uk ltd)"
	}

*SELEGILINE
*SOLIFENACIN
	if "`f'" == "solifenacin_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 6 if lower(productname)=="solifenacin 6mg / tamsulosin 400microgram modified-release tablets"
		replace mg = 6 if lower(productname)=="vesomni 6mg/0.4mg modified-release tablets (astellas pharma ltd)"
	}

*THEOPHYLLINE
	if "`f'" == "theophylline_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 120 if lower(productname)=="franol plus tablets (sanofi)"
		replace mg = 120 if lower(productname)=="franol tablets (sanofi)"
		replace mg = 250 if lower(productname)=="nuelin sa 250 tablets (meda pharmaceuticals ltd)"
		replace mg = 25 if lower(productname)=="theophylline with ephedrine & caffeine tablets"
	}

*THIORIAZINE
*TIZANIDINE
*TOLTERODINE
*TRAZODONE
*TRIAMTERENE
	if "`f'" == "triamterene_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 50 if lower(productname)=="benthiazide with triamterene capsules"
		replace mg = 50 if lower(productname)=="co-triamterzide 50mg/25mg tablets"
		replace mg = 50 if lower(productname)=="dyazide 50mg/25mg tablets (amco)"
		replace mg = 50 if lower(productname)=="dytide capsules (mercury pharma group ltd)"
		replace mg = 50 if lower(productname)=="frusene 50mg/40mg tablets (orion pharma (uk) ltd)"
		replace mg = 50 if lower(productname)=="furosemide with triamterene 40mgwith50mg tablet"
		replace mg = 50 if lower(productname)=="hydrochlorothiazide with triamterene 25mgwith50mg tablet"
		replace mg = 50 if lower(productname)=="kalspare tablet (dominion pharma)"
		replace mg = 50 if lower(productname)=="kalspare tablets (dhp healthcare ltd)"
		replace mg = 50 if lower(productname)=="triam-co 50mg/25mg tablets (ivax pharmaceuticals uk ltd)"
		replace mg = 50 if lower(productname)=="triamaxco 50mg/25mg tablets (ashbourne pharmaceuticals ltd)"
		replace mg = 50 if lower(productname)=="triamterene 50mg / benzthiazide 25mg capsules"
		replace mg = 50 if lower(productname)=="triamterene 50mg / chlortalidone 50mg tablets"
		replace mg = 50 if lower(productname)=="triamterene 50mg / furosemide 40mg tablets"
		replace mg = 50 if lower(productname)=="triamterene with hydrochlorothiazide 50mg + 25mg tablet"
	}

*TRIFLUROPERAZINE
	if "`f'" == "trifluoperazine_hydrochloride_gold.csv" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 1 if lower(productname)=="parstelin tablet (glaxosmithkline consumer healthcare)"
	}

*TRIHEXYPHENIDUL
*TRIMIPRAMINE
*TROSPIUM
*VENLAFAZINE
*WARFARIN

	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*CREATE UNIFORM VARIABLE, INCLUDING DOSE IN MG PER ML
	gen mgcomb = mg
	replace mgcomb = (mg/ml) if ml!=.
	replace mgcomb = mgalt if mgcomb==.
	replace mgcomb = (mgalt/mlalt) if mlalt!=. & mg==.

	*CLEAN DAILY DOSE BY REFORMATING THE MG AND ML VALUES
	*CARE WITH THIS PART IF DRUG HAS LOW DOSES, AS IT WILL MAKE MISTAKES IF QTY<DOSE
	gen daily_dose_clean = daily_dose
	recode daily_dose_clean (0=.)
	summarize daily_dose_clean, detail
	egen p1 = pctile(daily_dose_clean), p(1)
	egen p99 = pctile(daily_dose_clean), p(99)
	replace daily_dose_clean = . if daily_dose_clean < p1
	replace daily_dose_clean = . if daily_dose_clean > p99
	drop p1 p99
	gen dose_frequency_clean = dose_frequency
	recode dose_frequency_clean (0=.)
	replace daily_dose_clean = dose_frequency_clean if daily_dose_clean==. & dose_frequency_clean!=.

	*CLEAN QUANTITY, 1ST & 99TH CENTILES
	****LOSING SOME OF WHAT IS NEEDED WITH THIS APPROACH, BUT A GOOD CATCHALL FOR LATTER STAGES
	gen qty_clean = qty
	recode qty_clean (0=.)
	summarize qty_clean, detail
	egen p1 = pctile(qty_clean), p(1)
	egen p99 = pctile(qty_clean), p(99)
	replace qty_clean = . if qty_clean < p1
	replace qty_clean = . if qty_clean > p99
	drop p1 p99

	*CLEAN NUMDAYS, 3-56 DAYS
	**MAY CONSIDER THIS AS 3-183 DAYS
	gen numdays_clean = numdays
	recode numdays_clean (0=.)
	replace numdays_clean = dose_duration if numdays_clean==. & dose_duration!=.
	replace numdays_clean = . if numdays_clean < 3 | numdays_clean > 56

	*GENERATE ESTIMATED DURATION
	gen estimated_duration = numdays_clean
	replace estimated_duration = (qty_clean/daily_dose_clean) if estimated_duration==.
	*SET DAILY DOSE TO MISSING IF AN IMPLAUSIBLE VALUES
	**MAY SWITCH THIS TO 56 AS UPPER LIMIT
	gen estimated_duration_clean = estimated_duration
	replace estimated_duration_clean = . if estimated_duration<=3 | estimated_duration>=183

	*IMPUTE MISSING DOSE DURATION
	gen pracid = substr(patid, -5, 5)

	*IMPUTE DURATION USING MEDIAN VALUES
	preserve
	collapse (count) freq=(estimated_duration_clean) (median) median_duration=estimated_duration_clean, by(patid pracid prodcode qty)
	tempfile patdur
	save `patdur'
	restore

	preserve
	collapse (count) freq=(estimated_duration_clean) (median) median_duration_practice=estimated_duration_clean, by(pracid prodcode qty)
	tempfile pracdur
	save `pracdur'
	restore

	preserve
	collapse (median) median_duration_qty=estimated_duration_clean, by(prodcode qty)
	tempfile qtydur
	save `qtydur'
	restore

	preserve
	collapse (median) median_duration_prodcode=estimated_duration_clean, by(prodcode)
	tempfile proddur
	save `proddur'
	restore

	merge m:1 patid pracid prodcode qty using `patdur', nogen
	merge m:1 pracid prodcode qty using `pracdur', nogen
	merge m:1 prodcode qty using `qtydur', nogen
	merge m:1 prodcode using `proddur', nogen

	gen imputed_duration_median = cond(!missing(median_duration), median_duration, cond(!missing(median_duration_practice), median_duration_practice, cond(!missing(median_duration_qty), median_duration_qty, cond(!missing(median_duration_prodcode), median_duration_prodcode, .))))
	egen imputed_duration_medianmm = median(imputed_duration_median)
	replace imputed_duration_median = imputed_duration_medianmm if imputed_duration_median==.

	*DROP OVERLAPPING PERIODS / not needed if using DDS

	*IMPUTE DAILY DOSE USING MEDIAN
	preserve
	collapse (count) freq=(daily_dose_clean) (median) median_daily_dose=daily_dose_clean, by(patid pracid prodcode)
	tempfile patdose
	save `patdose'
	restore

	preserve
	collapse (count) freq=(daily_dose_clean) (median) median_daily_dose_practice=daily_dose_clean, by(pracid prodcode)
	tempfile pracdose
	save `pracdose'
	restore

	preserve
	collapse (median) median_daily_dose_prodcode=daily_dose_clean, by(prodcode)
	tempfile proddose
	save `proddose'
	restore

	merge m:1 patid pracid prodcode using `patdose', nogen
	merge m:1 pracid prodcode using `pracdose', nogen
	merge m:1 prodcode using `proddose', nogen

	gen imputed_daily_dose_median = cond(!missing(median_daily_dose), median_daily_dose, cond(!missing(median_daily_dose_practice), median_daily_dose_practice, cond(!missing(median_daily_dose_prodcode), median_daily_dose_prodcode, .)))
	egen imputed_daily_dose_medianmm = median(imputed_daily_dose_median)
	replace imputed_daily_dose_median = imputed_daily_dose_medianmm if imputed_daily_dose_median==.

	gen daily_dose_mg = .
	replace daily_dose_mg = mgcomb*imputed_daily_dose_median	
	gen totalmgs = imputed_duration_median * daily_dose_mg
		
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*CALCULATE DDD
	merge m:1 prodcode drugname using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\DDD_references\ddds-gold.dta"
	drop _merge
	drop if patid==""
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}
	
	gen ddd_clean = ddd
	egen mode_ddd = mode(ddd)
	replace ddd_clean = mode_ddd if ddd==.
	gen defined_onedaily_doses = daily_dose_mg / ddd_clean
	gen defined_totaldaily_doses = defined_onedaily_doses * imputed_duration_median
		
	preserve
	keep patid drugname drugtype defined_onedaily_doses defined_totaldaily_doses mg mgcomb ml daily_dose_mg imputed_daily_dose_median imputed_duration_median prn qty_clean productname ddd ddd_clean prodcode startdate totalmgs
	save "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/drug_specific_ddds/sensecheck/`base'.dta", replace
	restore
	
}

		*DEPOT DRUGS
	if "`f'" == "fluphenazine_hydrochloride_gold.csv" | "haloperidol_gold.csv" | "paliperidone_gold.csv" | "risperidone_gold.csv" | "baclofen_gold.csv" {
		di "Adjusting depot doses for `f'"
		replace defined_totaldaily_doses = defined_onedaily_doses if drugtype="parentral"
	}
*/