*CREATE A SINGLE SHEET DETAILING ALL FORMULATIONS OF MEDICATIONS
*LOOP THROUGH EACH MEDICATION THAT WILL BE INCLUDED
*PRODUCE A FREQUENCY TABLE AND SAVE IN A SINGLE FILW
*IMPORT DRUG DATASET AND MERGE WITH PRODUCT DESCRIPTION
clear
local i = 0
local myfilelist : dir "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/AURUM/" files "*.txt"

foreach f of local myfilelist {
	capture restore
	clear
	di "Processing `f'"
	local base = subinstr("`f'", ".csv" , "", .)
	local ++i
	import delimited "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/aurum/`f'", stringcols(1 3) clear
	*merge m:1 dosageid using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\Common_Dosage_Aurum\product.dta"
	merge m:1 prodcodeid using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\Common_Dosage_Aurum\fulldruglists\combined_lookup.dta"
	drop _merge
	drop if patid==""

	*DROP PRESCRIPTIONS PRIOR TO 01/01/2000
	gen startdate = date(issuedate, "DMY")
	format startdate %td
	drop if startdate < td(01jan2000)
	
	if _N == 0 {
		di "Skipping `f' due to no observations"
		continue
	}

	*DROP INELIGIBLE PRESCRIPTIONS
	merge m:1 patid using "S:\CALIBER_21_000660\Working_Datasets\derived\aurum-eligibility-abridged-rename.dta"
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

	*CLAIM DOSE FROM PRODUCT NAME
	local pat101 "([0-9]+\.?[0-9]*)\s*(mg|g|mcg|ng|miligram|microgram|gram|nanogram)s?\s*(?:/\s*([0-9]+\.?[0-9]*)\s*(?:ml|mililitre)s?)?"
	gen doseydose = .
	replace doseydose = real(regexs(1)) if regexm(lower(productname), "`pat101'")
	gen str15 doseydosetype = ""
	replace doseydosetype = regexs(2) if regexm(lower(productname), "`pat101'")
	gen milimils = .
	replace milimils = real(regexs(3)) if regexm(lower(productname), "`pat101'")
	gen str15 milimilstype = ""
	replace milimilstype = regexs(4) if regexm(lower(productname), "`pat101'")
	gen mg = .
	replace mg = doseydose if doseydosetype=="mg" | doseydosetype=="mgs"| doseydosetype=="miligram" | doseydosetype=="miligrams"
	replace mg = doseydose*1000 if doseydosetype=="g" | doseydosetype=="gs"| doseydosetype=="gram" | doseydosetype=="grams"
	replace mg = doseydose/1000 if doseydosetype=="mcg" | doseydosetype=="mcgs"| doseydosetype=="microgram" | doseydosetype=="micrograms"
	replace mg = doseydose/1000000 if doseydosetype=="ng" | doseydosetype=="ngs"| doseydosetype=="nanogram" | doseydosetype=="nanograms"
	gen ml = .
	replace ml = milimils
	
	*REPLACEMENT CODES
*ALIMEMAZINE
*ALPRAZOLAM
*ALVERINE
	if "`f'" == "alverine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 5 if lower(productname)=="spasmonal fibre granules"
	}


*AMITRIPTYLINE
	if "`f'" == "amitriptyline_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="triptafen tablets"
		replace mg = 10 if lower(productname)=="triptafen-m tablets"
	}

*AMANTADINE

*ATENOLOL
	if "`f'" == "atenolol_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 100 if lower(productname)=="atenix 100 tablets"
		replace mg = 25 if lower(productname)=="atenix 25 tablets"
		replace mg = 50 if lower(productname)=="atenix 50 tablets"
		replace mg = 100 if lower(productname)=="atenix co 100 tablets"
		replace mg = 50 if lower(productname)=="atenix co 50 tablets"
		replace mg = 50 if lower(productname)=="atenolol 50mg / nifedipine 20mg modified-release capsules"
		replace mg = 50 if lower(productname)=="beta-adalat modified-release capsules"
		replace mg = 100 if lower(productname)=="co-tenidone 100mg/25mg tablets"
		replace mg = 50 if lower(productname)=="co-tenidone 50mg/12.5mg tablets"
		replace mg = 100 if lower(productname)=="tenchlor 100mg/25mg tablets"
		replace mg = 25 if lower(productname)=="tenben 25mg/1.25mg capsules"
		replace mg = 50 if lower(productname)=="tenif 50mg/20mg modified-release capsules"
		replace mg = 50 if lower(productname)=="tenchlor 50mg/12.5mg tablets"
		replace mg = 50 if lower(productname)=="kalten capsules"
		replace mg = 50 if lower(productname)=="tenoret 50mg/12.5mg tablets"
		replace mg = 100 if lower(productname)=="tenoretic 100mg/25mg tablets"
	}

*AMOXAPINE
*ARIPIPRAZOLE
*ASENAPINE

*ATROPINE
	if "`f'" == "atropine_products_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="atropine 0.5% eye drops"
		drop if lower(productname)=="atropine 1% eye drops"
		drop if lower(productname)=="atropine 1% eye drops 0.5ml unit dose preservative free"
		drop if lower(productname)=="actonorm oral powder"
		drop if lower(productname)=="atropine 1% eye ointment"
		replace mg = 0.025 if lower(productname)=="co-phenotrope 2.5mg/0.025mg tablets"
		replace mg = 0.025 if lower(productname)=="dymotil 2.5mg/25microgram tablets"
		drop if lower(productname)=="homatropine 1% eye drops"
		drop if lower(productname)=="homatropine 2% eye drops"
		drop if lower(productname)=="homatropine 2% eye drops 0.5ml unit dose preservative free"
		drop if lower(productname)=="isopto atropine 1% eye drops"
		replace mg = 0.025 if lower(productname)=="lomotil 2.5mg/25microgram tablets"
		drop if lower(productname)=="minims atropine sulfate 1% eye drops 0.5ml unit dose"
		drop if lower(productname)=="minims homatropine hydrobromide 2% eye drops 0.5ml unit dose"
	}

*BACLOFEN
*BELLADONNA
	if "`f'" == "belladonna_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="belladonna medicated plaster 28cm x 17.5cm"
		drop if lower(productname)=="belladonna medicated plaster 9.5cm x 12.5cm"
		drop if lower(productname)=="belladonna tincture"
	}

*BENZTROPINE
*BROMPHENIRAMINE
	if "`f'" == "brompheniramine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution"
		replace mg = 3 if lower(productname)=="dimotane plus paediatric elixir"
		replace ml = 1 if lower(productname)=="dimotane plus paediatric elixir"
		drop if lower(productname)=="dimotapp la tablet (wyeth consumer healthcare)"
	}

*BUPROPION
	if "`f'" == "brompheniramine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 90 if lower(productname)=="mysimba 8mg/90mg modified-release tablets"
	}
 
*CAPTOPRIL
	if "`f'" == "captopril_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 50 if lower(productname)=="acezide 25mg/50mg tablets"
		replace mg = 50 if lower(productname)=="capozide 25mg/50mg tablets"
		replace mg = 25 if lower(productname)=="capozide ls 12.5mg/25mg tablets"
		replace mg = 25 if lower(productname)=="co-zidocapt 12.5mg/25mg tablets"
		replace mg = 50 if lower(productname)=="co-zidocapt 25mg/50mg tablets"
	}

*CARBEMAZEPINE
*CARBIDOPA-LEVODOPA
	if "`f'" == "carbidopa-levodopa_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="caramet 25mg/100mg cr tablets"
		replace mg = 50 if lower(productname)=="caramet 50mg/200mg cr tablets"
		replace mg = 10 if lower(productname)=="co-careldopa 10mg/100mg tablets"
		replace mg = 12.5 if lower(productname)=="co-careldopa 12.5mg/50mg tablets"
		replace mg = 12.5 if lower(productname)=="co-careldopa 12.5mg/50mg/5ml oral suspension"
		replace ml = 5 if lower(productname)=="co-careldopa 12.5mg/50mg/5ml oral suspension"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg modified-release tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg tablets"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral solution"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral suspension"
		replace ml = 5 if lower(productname)=="co-careldopa 25mg/100mg/5ml oral suspension"
		replace mg = 25 if lower(productname)=="co-careldopa 25mg/250mg tablets"
		replace mg = 50 if lower(productname)=="co-careldopa 50mg/200mg modified-release tablets"
		replace mg = 5 if lower(productname)=="co-careldopa 5mg/20mg/1ml intestinal gel 100ml cassette"
		replace ml = 1 if lower(productname)=="co-careldopa 5mg/20mg/1ml intestinal gel 100ml cassette"
		replace mg = 5 if lower(productname)=="duodopa intestinal gel 100ml cassette"
		replace mg = 25 if lower(productname)=="half sinemet cr 25mg/100mg tablets"
		replace ml = 25 if lower(productname)=="lecado 100mg/25mg modified-release tablets"
		replace mg = 50 if lower(productname)=="lecado 200mg/50mg modified-release tablets"
		replace ml = 25 if lower(productname)=="levodopa 100mg / carbidopa 25mg / entacapone 200mg tablets"
		replace mg = 31.25 if lower(productname)=="levodopa 125mg / carbidopa 31.25mg / entacapone 200mg tablets"
		replace mg = 37.5 if lower(productname)=="levodopa 150mg / carbidopa 37.5mg / entacapone 200mg tablets"
		replace mg = 43.75 if lower(productname)=="levodopa 175mg / carbidopa 43.75mg / entacapone 200mg tablets"
		replace mg = 50 if lower(productname)=="levodopa 200mg / carbidopa 50mg / entacapone 200mg tablets"
		replace mg = 12.5 if lower(productname)=="levodopa 50mg / carbidopa 12.5mg / entacapone 200mg tablets"
		replace mg = 18.75 if lower(productname)=="levodopa 75mg / carbidopa 18.75mg / entacapone 200mg tablets"
		replace mg = 25 if lower(productname)=="sastravi 100mg/25mg/200mg tablets"
		replace mg = 31.25 if lower(productname)=="sastravi 125mg/31.25mg/200mg tablets"
		replace mg = 37.5 if lower(productname)=="sastravi 150mg/37.5mg/200mg tablets"
		replace mg = 43.75 if lower(productname)=="sastravi 175mg/43.75mg/200mg tablets"
		replace mg = 50 if lower(productname)=="sastravi 200mg/50mg/200mg tablets"
		replace mg = 12.5 if lower(productname)=="sastravi 50mg/12.5mg/200mg tablets"
		replace mg = 18.75 if lower(productname)=="sastravi 75mg/18.75mg/200mg tablets"
		replace mg = 10 if lower(productname)=="sinemet 10mg/100mg tablets"
		replace mg = 12.5 if lower(productname)=="sinemet 12.5mg/50mg tablets"
		replace mg = 25 if lower(productname)=="sinemet 25mg/250mg tablets"
		replace mg = 50 if lower(productname)=="sinemet cr 50mg/200mg tablets"
		replace mg = 25 if lower(productname)=="sinemet plus 25mg/100mg tablets"
		replace mg = 25 if lower(productname)=="stalevo 100mg/25mg/200mg tablets"
		replace mg = 37.5 if lower(productname)=="stalevo 150mg/37.5mg/200mg tablets"
		replace mg = 31.25 if lower(productname)=="stalevo 125mg/31.25mg/200mg tablets"
		replace mg = 43.75 if lower(productname)=="stalevo 175mg/43.75mg/200mg tablets"
		replace mg = 50 if lower(productname)=="stalevo 200mg/50mg/200mg tablets"
		replace mg = 12.5 if lower(productname)=="stalevo 50mg/12.5mg/200mg tablets"
		replace mg = 18.75 if lower(productname)=="stalevo 75mg/18.75mg/200mg tablets"
		replace mg = 25 if lower(productname)=="stanek 100mg/25mg/200mg tablets"
		replace mg = 31.25 if lower(productname)=="stanek 125mg/31.25mg/200mg tablets"
		replace mg = 37.5 if lower(productname)=="stanek 150mg/37.5mg/200mg tablets"
		replace mg = 43.75 if lower(productname)=="stanek 175mg/43.75mg/200mg tablets"
		replace mg = 50 if lower(productname)=="stanek 200mg/50mg/200mg tablets"
		replace mg = 12.5 if lower(productname)=="stanek 50mg/12.5mg/200mg tablets"
		replace mg = 18.75 if lower(productname)=="stanek 75mg/18.75mg/200mg tablets"
		replace mg = 50 if lower(productname)=="tilolec 200mg/50mg modified-release tablets"
	}

*CARISOPRODOL
*CETIRIZINE
*CHLORPHENIRAMINE
	if "`f'" == "chlorphenamine___chlorpheniramine_maleate_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.4 if lower(productname)=="galpseud plus linctus"
		replace ml = 1 if lower(productname)=="galpseud plus linctus"
		replace mg = 10 if lower(productname)=="haymine tablets"
		replace mg = 2 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
	}

*CHLORPROMAZINE
*CHLORTHALIDONE
	if "`f'" == "chlorthalidone___chlortalidone_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="atenix co 100 tablets"
		replace mg = 12.5 if lower(productname)=="atenix co 50 tablets"
		replace mg = 25 if lower(productname)=="co-tenidone 100mg/25mg tablets"
		replace mg = 12.5 if lower(productname)=="co-tenidone 50mg/12.5mg tablets"
		replace mg = 25 if lower(productname)=="tenchlor 100mg/25mg tablets"
		replace mg = 12.5 if lower(productname)=="tenchlor 50mg/12.5mg tablets"
		replace mg = 12.5 if lower(productname)=="tenoret 50mg/12.5mg tablets"
		replace mg = 25 if lower(productname)=="tenoretic 100mg/25mg tablets"
		replace mg = 50 if lower(productname)=="triamterene 50mg / chlortalidone 50mg tablets"
		replace mg = 50 if lower(productname)=="kalspare tablets"
	}

*CIMETIDINE
	if "`f'" == "cimetidine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="peptimax 200 tablets"
		replace mg = 400 if lower(productname)=="peptimax 400 tablets"
	}

*CLEMASTINE
*CLIDINIUM
*CLOMIPRAMINE
*CLORAZEPATE
*CLOZAPINE
*CODEINE
	if "`f'" == "codeine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 8 if lower(productname)=="aspirin 500mg / codeine 8mg dispersible tablets sugar free"
		replace mg = 1.14 if lower(productname)=="benylin with codeine oral solution"
		replace ml = 1 if lower(productname)=="benylin with codeine oral solution"
		replace mg = 12.8 if lower(productname)=="co-codamol 12.8mg/500mg tablets"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg capsules"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg effervescent tablets sugar free"
		replace mg = 15 if lower(productname)=="co-codamol 15mg/500mg tablets"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent powder sachets sugar free"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg effervescent tablets"
		replace mg = 30 if lower(productname)=="co-codamol 30mg/500mg tablets"
		replace mg = 60 if lower(productname)=="co-codamol 60mg/1000mg tablets"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg caplets"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg capsules"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg effervescent tablets"
		replace mg = 8 if lower(productname)=="co-codamol 8mg/500mg tablets"
		replace mg = 8 if lower(productname)=="co-codaprin 8mg/400mg dispersible tablets"
		replace mg = 8 if lower(productname)=="co-codaprin 8mg/400mg tablets"
		replace mg = 20 if lower(productname)=="codafen continus tablets"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg capsules"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg effervescent tablets"
		replace mg = 15 if lower(productname)=="codipar 15mg/500mg tablets"
		replace mg = 8 if lower(productname)=="codis 500 dispersible tablets"
		replace mg = 12.8 if lower(productname)=="cuprofen plus tablets"
		replace mg = 30 if lower(productname)=="emcozin 30mg/500mg tablets"
		replace mg = 12.8 if lower(productname)=="ibuprofen 200mg / codeine 12.8mg tablets"
		replace mg = 20 if lower(productname)=="ibuprofen 300mg modified-release / codeine 20mg tablets"
		replace mg = 5 if lower(productname)=="kaodene oral suspension"
		replace ml = 5 if lower(productname)=="kaodene oral suspension"
		replace mg = 5 if lower(productname)=="kaolin light 1.5g/5ml / codeine 5mg/5ml oral suspension sugar free"
		replace ml = 5 if lower(productname)=="kaolin light 1.5g/5ml / codeine 5mg/5ml oral suspension sugar free"
		replace mg = 15 if lower(productname)=="kapake 15mg/500mg tablets"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg effervescent tablets"
		replace mg = 30 if lower(productname)=="kapake 30mg/500mg tablets"
		replace mg = 30 if lower(productname)=="kapake insts 30mg/500mg effervescent powder sachets"
		replace mg = 60 if lower(productname)=="kapake insts 60mg/1000mg effervescent powder sachets"
		replace mg = 30 if lower(productname)=="medocodene 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="medocodene 30mg/500mg effervescent tablets"
		replace mg = 8 if lower(productname)=="migraleve pink tablets"
		replace mg = 8 if lower(productname)=="migraleve yellow tablets"
		replace mg = 12.8 if lower(productname)=="nurofen plus tablets"
		replace mg = 12.8 if lower(productname)=="panadol ultra 12.8mg/500mg tablets"
		replace mg = 8 if lower(productname)=="paracodol 8mg/500mg capsules"
		replace mg = 8 if lower(productname)=="paracodol 8mg/500mg effervescent tablets"
		replace mg = 10 if lower(productname)=="propain caplets"
		replace mg = 12.8 if lower(productname)=="solpadeine max 12.8mg/500mg tablets"
		replace mg = 12.8 if lower(productname)=="solpadeine max soluble tablets"
		replace mg = 8 if lower(productname)=="solpadeine plus capsules"
		replace mg = 8 if lower(productname)=="solpadeine plus soluble tablets"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg caplets"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="solpadol 30mg/500mg effervescent tablets"
		replace mg = 12.8 if lower(productname)=="solpaflex tablets"
		replace mg = 10 if lower(productname)=="syndol caplets"
		replace mg = 30 if lower(productname)=="tylex 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="tylex 30mg/500mg effervescent tablets"
		replace mg = 8 if lower(productname)=="veganin tablets"
		replace mg = 30 if lower(productname)=="zapain 30mg/500mg capsules"
		replace mg = 30 if lower(productname)=="zapain 30mg/500mg tablets"
	}

*COLCHICINE
*CYPROHEPTADINE
*DARIFENACIN
*DESLORATADINE
*DIAZEPAM
*DICYCLOMINE
	if "`f'" == "dicyclomine___dicycloverine_hydrochloride_gold.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2.5 if lower(productname)=="kolanticon gel"
		replace ml = 5 if lower(productname)=="kolanticon gel"
		replace mg = 20 if lower(productname)=="merbentyl 20 tablets"
	}

*DIGOXIN
	if "`f'" == "digoxin_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.125 if lower(productname)=="lanoxin 125 tablets"
	}

*DIMENHYDRINATE
	if "`f'" == "dimenhydrinate_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 40 if lower(productname)=="arlevert tablets"
		replace mg = 40 if lower(productname)=="cinnarizine 20mg / dimenhydrinate 40mg tablets"
	}

*DIPHENYDRAMINE
	if "`f'" == "diphenhydramine_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"	
		drop if lower(productname)=="benadryl skin allergy relief cream"
		drop if lower(productname)=="benadryl skin allergy relief lotion"
		replace mg = 2.8 if lower(productname)=="benylin with codeine oral solution"
		replace ml = 1 if lower(productname)=="benylin with codeine oral solution"
		replace mg = 2 if lower(productname)=="covonia night time formula oral solution"
		replace ml = 1 if lower(productname)=="covonia night time formula oral solution"
		replace mg = 10 if lower(productname)=="diphenhydramine 10mg/5ml / dextromethorphan 6.65mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="diphenhydramine 10mg/5ml / dextromethorphan 6.65mg/5ml oral solution sugar free"
		replace mg = 14 if lower(productname)=="histalix syrup"
		replace ml = 5 if lower(productname)=="histalix syrup"
		replace mg = 5 if lower(productname)=="propain caplets"
		replace mg = 25 if lower(productname)=="panadol nightpain tablets"
	}

*DIPYRIDAMOLE
	if "`f'" == "dipyridamole_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="asasantin retard capsules"
		replace mg = 200 if lower(productname)=="molita 200mg/25mg modified-release capsules"
		replace mg = 200 if lower(productname)=="dipyridamole 200mg modified-release / aspirin 25mg capsules"
	}

*DISOPYRAMIDE
*DOXEPIN
	if "`f'" == "doxepin_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="doxepin 5% cream"
		drop if lower(productname)=="xepin 5% cream"
	}

*DOXYLAMINE
	if "`f'" == "doxylamine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="xonvea 10mg/10mg gastro-resistant tablets"
		replace mg = 5 if lower(productname)=="syndol caplets"
	}

*ENTACAPONE
	if "`f'" == "entacapone_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="levodopa 100mg / carbidopa 25mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 125mg / carbidopa 31.25mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 150mg / carbidopa 37.5mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 175mg / carbidopa 43.75mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 200mg / carbidopa 50mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 50mg / carbidopa 12.5mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="levodopa 75mg / carbidopa 18.75mg / entacapone 200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 100mg/25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 125mg/31.25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 150mg/37.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 175mg/43.75mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 200mg/50mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 50mg/12.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="sastravi 75mg/18.75mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 100mg/25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 125mg/31.25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 150mg/37.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 175mg/43.75mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 200mg/50mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 50mg/12.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stalevo 75mg/18.75mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 100mg/25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 125mg/31.25mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 150mg/37.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 175mg/43.75mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 200mg/50mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 50mg/12.5mg/200mg tablets"
		replace mg = 200 if lower(productname)=="stanek 75mg/18.75mg/200mg tablets"
	}

*FENTANYL - dose is in mcg/hr for transdermal patches, ammend ddd in chart
*FESOTERODINE
*FLAVOXATE
	if "`f'" == "flavoxate_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="urispas 200 tablets"
	}

*FLUPHENAZINE
	if "`f'" == "fluphenazine_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 1.5 if lower(productname)=="motipress tablets"
		replace mg = 0.5 if lower(productname)=="motival 10mg/500microgram tablets"
		replace mg = 0.5 if lower(productname)=="nortriptyline 10mg / fluphenazine 500microgram tablets"
	}

*FLUVOXAMINE
*FUROSEMIDE
	if "`f'" == "furosemide_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 80 if lower(productname)=="co-amilofruse 10mg/80mg tablets"
		replace mg = 20 if lower(productname)=="co-amilofruse 2.5mg/20mg tablets"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg tablets"
		replace mg = 40 if lower(productname)=="co-amilofruse 5mg/40mg/5ml oral suspension"
		replace ml = 5 if lower(productname)=="co-amilofruse 5mg/40mg/5ml oral suspension"
		replace mg = 40 if lower(productname)=="diumide-k continus tablets"
		replace mg = 40 if lower(productname)=="froop co 5mg/40mg tablets"
		replace mg = 40 if lower(productname)=="fru-co 5mg/40mg tablets"
		replace mg = 40 if lower(productname)=="frumil 40mg/5mg tablets"
		replace mg = 80 if lower(productname)=="frumil forte 10mg/80mg tablets"
		replace mg = 20 if lower(productname)=="frumil ls 20mg/2.5mg tablets"
		replace mg = 40 if lower(productname)=="frusene 50mg/40mg tablets"
		replace mg = 20 if lower(productname)=="furosemide 20mg / potassium chloride 750mg (potassium 10mmol) modified-release tablets"
		replace mg = 40 if lower(productname)=="furosemide 40mg / potassium chloride 600mg (potassium 8mmol) modified-release tablets"
		replace mg = 20 if lower(productname)=="lasikal modified-release tablets"
		replace mg = 20 if lower(productname)=="lasilactone 20mg/50mg capsules"
		replace mg = 40 if lower(productname)=="lasoride 5mg/40mg tablets"
		replace mg = 20 if lower(productname)=="spironolactone 50mg / furosemide 20mg capsules"
		replace mg = 40 if lower(productname)=="triamterene 50mg / furosemide 40mg tablets"
	}

*HALOPERIDOL
*HYDRALAZINE
*HYDROCORTISONE
	if "`f'" == "hydrocortisone_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		drop if lower(productname)=="actinac lotion"
		drop if lower(productname)=="alphaderm 1%/10% cream"
		drop if lower(productname)=="alphosyl hc cream"
		replace mg = 5 if lower(productname)=="anugesic-hc suppositories"
		drop if lower(productname)=="anugesic hc cream"
		replace mg = 5 if lower(productname)=="anusol hc suppositories"
		drop if lower(productname)=="anusol hc ointment"
		drop if lower(productname)=="anusol plus hc ointment"
		replace mg = 5 if lower(productname)=="anusol plus hc suppositories"
		drop if lower(productname)=="calmurid hc cream"
		drop if lower(productname)=="canesten hc cream"
		drop if lower(productname)=="canesten hydrocortisone cream"
		drop if lower(productname)=="chlorquinaldol 3% / hydrocortisone butyrate 0.1% cream"
		drop if lower(productname)=="chlorquinaldol 3% / hydrocortisone butyrate 0.1% ointment"
		drop if lower(productname)=="cinchocaine 0.5% / hydrocortisone 0.5% ointment"
		replace mg = 5 if lower(productname)=="cinchocaine 5mg / hydrocortisone 5mg suppositories"
		drop if lower(productname)=="clioquinol 3% / hydrocortisone 1% cream"
		drop if lower(productname)=="colifoam 10% aerosol"
		drop if lower(productname)=="daktacort 2%/1% cream"
		drop if lower(productname)=="daktacort hydrocortisone 0.1% cream"
		drop if lower(productname)=="daktacort ointment"
		drop if lower(productname)=="dermacort hydrocortisone 0.1% cream"
		drop if lower(productname)=="dioderm 0.1% cream"
		drop if lower(productname)=="econacort cream"
		drop if lower(productname)=="econazole 1% / hydrocortisone 1% cream"
		drop if lower(productname)=="efcortelan 0.5% cream"
		drop if lower(productname)=="efcortelan 0.5% ointment"
		drop if lower(productname)=="efcortelan 1% cream"	
		drop if lower(productname)=="efcortelan 1% ointment"
		drop if lower(productname)=="efcortelan 2.5% cream"
		drop if lower(productname)=="efcortelan 2.5% ointment"
		drop if lower(productname)=="eurax hc cream"
		drop if lower(productname)=="eurax hydrocortisone cream"
		drop if lower(productname)=="fucidin h cream"
		drop if lower(productname)=="fucidin h ointment"
		drop if lower(productname)=="gentamicin 0.3% / hydrocortisone acetate 1% ear drops"
		drop if lower(productname)=="gentisone hc ear drops"
		drop if lower(productname)=="germoloids hc spray"
		drop if lower(productname)=="gregoderm ointment"
		drop if lower(productname)=="hydrocortisone 0.1% cream"
		drop if lower(productname)=="hydrocortisone 0.1% topical emulsion"
		drop if lower(productname)=="hydrocortisone 0.25% / crotamiton 10% cream"
		drop if lower(productname)=="hydrocortisone 0.5% cream"
		drop if lower(productname)=="hydrocortisone 0.5% ointment"
		drop if lower(productname)=="hydrocortisone 1% / clioquinol 3% ointment"
		drop if lower(productname)=="hydrocortisone 1% / clotrimazole 1% cream"
		drop if lower(productname)=="hydrocortisone 1% / miconazole 2% cream"
		drop if lower(productname)=="hydrocortisone 1% / miconazole 2% ointment"
		drop if lower(productname)=="hydrocortisone 1% / pramocaine 1% foam enema"
		drop if lower(productname)=="hydrocortisone 1% / urea 10% cream"
		drop if lower(productname)=="hydrocortisone 1% cream"
		drop if lower(productname)=="hydrocortisone 1% eye ointment"
		drop if lower(productname)=="hydrocortisone 1% ointment"
		drop if lower(productname)=="hydrocortisone 1.5% / neomycin 0.5% ear/eye drops"
		drop if lower(productname)=="hydrocortisone 1.5% / neomycin 0.5% ear/eye ointment"
		drop if lower(productname)=="hydrocortisone 10% foam aerosol enema"
		drop if lower(productname)=="hydrocortisone 2.5% cream"
		drop if lower(productname)=="hydrocortisone 2.5% eye ointment"
		drop if lower(productname)=="hydrocortisone 2.5% ointment"
		drop if lower(productname)=="hydrocortisone acetate 0.5% eye ointment"
		drop if lower(productname)=="hydrocortisone acetate 1% / fusidic acid 2% cream"
		drop if lower(productname)=="hydrocortisone acetate 1% / sodium fusidate 2% ointment"
		drop if lower(productname)=="hydrocortisone acetate 1% eye drops"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% cream"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% ointment"
		drop if lower(productname)=="hydrocortisone butyrate 0.1% scalp lotion"
		drop if lower(productname)=="hydrocortisone sodium phosphate 3.35mg/ml eye drops 0.4ml unit dose preservative free"
		drop if lower(productname)=="hydromol hc intensive cream"
		drop if lower(productname)=="lidocaine 1% / hydrocortisone 0.2% spray"
		drop if lower(productname)=="lidocaine 5% / hydrocortisone acetate 0.275% ointment"
		drop if lower(productname)=="locoid 0.1% cream"
		drop if lower(productname)=="locoid 0.1% lipocream"
		drop if lower(productname)=="locoid 0.1% ointment"
		drop if lower(productname)=="locoid 0.1% scalp lotion"
		drop if lower(productname)=="locoid c cream"
		drop if lower(productname)=="locoid c ointment"
		drop if lower(productname)=="locoid crelo 0.1% topical emulsion"
		drop if lower(productname)=="mildison lipocream 1% cream"
		drop if lower(productname)=="neo-cortef ear/eye drops"
		drop if lower(productname)=="neo-cortef ear/eye ointment"
		drop if lower(productname)=="nystaform hc cream"
		drop if lower(productname)=="nystaform hc ointment"
		drop if lower(productname)=="nystatin 100,000units/g / chlorhexidine acetate 1% / hydrocortisone 1% ointment"
		drop if lower(productname)=="nystatin 100,000units/g / chlorhexidine hydrochloride 1% / hydrocortisone 0.5% cream"
		drop if lower(productname)=="otosporin ear drops"
		drop if lower(productname)=="oxytetracycline 3% / hydrocortisone 1% ointment"
		drop if lower(productname)=="perinal spray"
		drop if lower(productname)=="pigmanorm cream"
		drop if lower(productname)=="proctofoam hc foam enema"
		drop if lower(productname)=="proctosedyl ointment"
		replace mg = 5 if lower(productname)=="proctosedyl suppositories"
		drop if lower(productname)=="quinocort cream"
		drop if lower(productname)=="softacort 3.35mg/ml eye drops 0.4ml unit dose"
		drop if lower(productname)=="terra-cortril nystatin cream"
		drop if lower(productname)=="terra-cortril ointment"
		drop if lower(productname)=="timodine cream"
		drop if lower(productname)=="uniroid hc ointment"
		replace mg = 5 if lower(productname)=="uniroid hc suppositories"
		drop if lower(productname)=="vioform-hydrocortisone cream"
		drop if lower(productname)=="vioform-hydrocortisone ointment"
		drop if lower(productname)=="xyloproct 5%/0.275% ointment"
		drop if lower(productname)=="zenoxone 1% cream"
		drop if lower(productname)=="hydrocortisone powder"
	}

*HYDROXYZINE
*IMPRAMINE
*ISOSORBIDE
	if "`f'" == "isosorbide_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="angeze 10 tablets"
		replace mg = 20 if lower(productname)=="angeze 20 tablets"
		replace mg = 60 if lower(productname)=="aspirin 150mg / isosorbide mononitrate 60mg modified-release tablets"
		replace mg = 60 if lower(productname)=="aspirin 75mg / isosorbide mononitrate 60mg modified-release tablets"
		replace mg = 20 if lower(productname)=="cedocard retard 20 tablets"
		replace mg = 40 if lower(productname)=="cedocard retard 40 tablets"
		replace mg = 60 if lower(productname)=="chemydur 60xl tablets"
		replace mg = 10 if lower(productname)=="cibral 10 tablets"
		replace mg = 20 if lower(productname)=="cibral 20 tablets"
		replace mg = 40 if lower(productname)=="cibral 40 tablets"
		replace mg = 60 if lower(productname)=="cibral xl 60 tablets"
		replace mg = 25 if lower(productname)=="dynamin xl25 capsules"
		replace mg = 50 if lower(productname)=="dynamin xl50 capsules"
		replace mg = 10 if lower(productname)=="elantan 10 tablets"
		replace mg = 20 if lower(productname)=="elantan 20 tablets"
		replace mg = 40 if lower(productname)=="elantan 40 tablets"
		replace mg = 25 if lower(productname)=="elantan la25 capsules"
		replace mg = 50 if lower(productname)=="elantan la50 capsules"
		replace mg = 40 if lower(productname)=="eumon 40 xl tablets"
		replace mg = 60 if lower(productname)=="eumon 60 xl tablets"
		replace mg = 60 if lower(productname)=="imazin xl forte tablets"
		replace mg = 60 if lower(productname)=="imazin xl tablets"
		replace mg = 60 if lower(productname)=="isib 60xl tablets"
		replace mg = 10 if lower(productname)=="ismo 10 tablets"
		replace mg = 20 if lower(productname)=="ismo 20 tablets"
		replace mg = 40 if lower(productname)=="ismo 40 tablets"
		replace mg = 25 if lower(productname)=="isodur 25xl capsules"
		replace mg = 50 if lower(productname)=="isodur 50xl capsules"
		replace mg = 20 if lower(productname)=="isoket retard 20 tablets"
		replace mg = 40 if lower(productname)=="isoket retard 40 tablets"
		replace mg = 25 if lower(productname)=="isotard 25xl tablets"
		replace mg = 40 if lower(productname)=="isotard 40xl tablets"
		replace mg = 50 if lower(productname)=="isotard 50xl tablets"
		replace mg = 60 if lower(productname)=="isotard 60xl tablets"
		replace mg = 50 if lower(productname)=="mcr-50 modified-release capsules"
		replace mg = 60 if lower(productname)=="modisal 60 xl tablets"
		replace mg = 25 if lower(productname)=="modisal la25 capsules"
		replace mg = 50 if lower(productname)=="modisal la50 capsules"
		replace mg = 60 if lower(productname)=="monigen xl 60 tablets"
		replace mg = 60 if lower(productname)=="monit xl60 tablets"
		replace mg = 60 if lower(productname)=="monosorb xl 60 tablets"
		replace mg = 20 if lower(productname)=="sorbid-20 sa capsules"
		replace mg = 40 if lower(productname)=="sorbid-40 sa capsules"
		replace mg = 60 if lower(productname)=="xismox xl 60 tablets"
		replace mg = 40 if lower(productname)=="zemon 40 xl tablets"
		replace mg = 60 if lower(productname)=="zemon 60 xl tablets"
		replace mg = 60 if lower(productname)=="tardisc xl 60 tablets"
	}

*LEVOCETRIZINE
*LOPERAMIDE
	if "`f'" == "loperamide_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2 if lower(productname)=="imodium plus caplets"
		replace mg = 2 if lower(productname)=="imodium plus chewable tablets"
		replace mg = 2 if lower(productname)=="imodium plus comfort tablets"
	}

*LORATIDINE
*LOXAPINE
*MEPERIDINE/PETHIDINE
	if "`f'" == "meperidine___pethidine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules"
		replace ml = 1 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules"
	}

*METHOCARBAMOL
	if "`f'" == "methocarbamol_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 750 if lower(productname)=="robaxin 750 tablets"
	}

*METHORIMEPRAZINE
*METOCLOPRAMIDE
	if "`f'" == "metoclopramide_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="aspirin 900mg / metoclopramide 10mg oral powder sachets sugar free"
		replace mg = 10 if lower(productname)=="migramax oral powder sachets"
		replace mg = 5 if lower(productname)=="migravess 5mg+325mg effervescent tablet (bayer plc)"
		replace mg = 5 if lower(productname)=="paracetamol 500mg / metoclopramide 5mg effervescent powder sachets sugar free"
		replace mg = 5 if lower(productname)=="paracetamol 500mg / metoclopramide 5mg tablets"
		replace mg = 5 if lower(productname)=="paramax sachets"
		replace mg = 5 if lower(productname)=="paramax tablets"
	}

*METOPROLOL
	if "`f'" == "metoprolol_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 200 if lower(productname)=="co-betaloc sa tablets"
		replace mg = 100 if lower(productname)=="co-betaloc tablets"
		replace mg = 100 if lower(productname)=="metoprolol 100mg / hydrochlorothiazide 12.5mg tablets"
	}

*MIRTAZAPINE
*MORPHINE
	if "`f'" == "morphine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2.29 if lower(productname)=="chloroform and morphine tincture"
		replace ml = 1 if lower(productname)=="chloroform and morphine tincture"
		replace mg = 10 if lower(productname)=="cyclimorph 10 solution for injection 1ml ampoules"
		replace ml = 1 if lower(productname)=="cyclimorph 10 solution for injection 1ml ampoules"
		replace mg = 15 if lower(productname)=="cyclimorph 15 solution for injection 1ml ampoules"
		replace ml = 1 if lower(productname)=="cyclimorph 15 solution for injection 1ml ampoules"
		replace mg = 91.6 if lower(productname)=="kaolin and morphine mixture"
		replace ml = 1000 if lower(productname)=="kaolin and morphine mixture"
		drop if lower(productname)=="morphine 0.1% in intrasite gel"
		drop if lower(productname)=="morphine 0.2% in intrasite gel"
		replace mg = 1 if lower(productname)=="morphine and cocaine elixir"
		replace ml = 1 if lower(productname)=="morphine and cocaine elixir"
		replace mg = 1 if lower(productname)=="morphine hydrochloride powder"
		replace ml = 1 if lower(productname)=="morphine hydrochloride powder"
		replace mg = 10 if lower(productname)=="morphine tartrate 10mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace ml = 1 if lower(productname)=="morphine tartrate 10mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace mg = 15 if lower(productname)=="morphine tartrate 15mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
		replace ml = 1 if lower(productname)=="morphine tartrate 15mg/1ml / cyclizine tartrate 50mg/1ml solution for injection ampoules"
	}

*NEFOPAM
*NIFEDIPINE
	if "`f'" == "nifedipine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 10 if lower(productname)=="adipine mr 10 tablets"
		replace mg = 20 if lower(productname)=="adipine mr 20 tablets"
		replace mg = 10 if lower(productname)=="angiopine 10 capsules"
		replace mg = 20 if lower(productname)=="atenolol 50mg / nifedipine 20mg modified-release capsules"
		replace mg = 20 if lower(productname)=="beta-adalat modified-release capsules"
		replace mg = 10 if lower(productname)=="calchan mr 10 tablets"
		replace mg = 20 if lower(productname)=="calchan mr 20 tablets"
		replace mg = 40 if lower(productname)=="fortipine la 40 tablets"
		replace mg = 20 if lower(productname)=="hypolar retard 20 tablets"
		replace mg = 30 if lower(productname)=="hypolar xl 30 tablets"
		replace mg = 10 if lower(productname)=="nifedipress mr 10 tablets"
		replace mg = 20 if lower(productname)=="nifedipress mr 20 tablets"
		replace mg = 60 if lower(productname)=="slofedipine xl 60 tablets"
		replace mg = 20 if lower(productname)=="tenif 50mg/20mg modified-release capsules"
		replace mg = 10 if lower(productname)=="tensipine mr 10 tablets"
		replace mg = 20 if lower(productname)=="tensipine mr 20 tablets"
		replace mg = 20 if lower(productname)=="valni 20 retard tablets"	
	}

*NORTIPTYLINE	
	if "`f'" == "nortriptyline_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 30 if lower(productname)=="motipress tablets"
		replace mg = 10 if lower(productname)=="motival 10mg/500microgram tablets"
		replace mg = 10 if lower(productname)=="nortriptyline 10mg / fluphenazine 500microgram tablets"
	}

*OLANZAPINE
*ORPHENADRINE
*OXCARBAZEPINE
*OXYBUTYNIN (transdermal are per 24h)
*PALIPERIDONE
*PAROXETINE
*PERPHENAZINE
	if "`f'" == "perphenazine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 2 if lower(productname)=="amitriptyline 10mg / perphenazine 2mg tablets"
		replace mg = 2 if lower(productname)=="amitriptyline 25mg / perphenazine 2mg tablets"
		replace mg = 2 if lower(productname)=="triptafen tablets"
		replace mg = 2 if lower(productname)=="triptafen-m tablets"
	}

*PIMOZIDE
*PRAMIPREXOLE
*PREDNISOLONE
*PROCHLORPERAZINE
*PROMETHAZINE
	if "`f'" == "promethazine_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 25 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules"
		replace ml = 1 if lower(productname)=="pamergan p100 solution for injection 2ml ampoules"
		replace mg = 1.5 if lower(productname)=="pholcodine 1.5mg/5ml / promethazine 1.5mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pholcodine 1.5mg/5ml / promethazine 1.5mg/5ml oral solution sugar free"
		replace mg = 1.5 if lower(productname)=="tixylix night cough oral solution"
		replace ml = 5 if lower(productname)=="tixylix night cough oral solution"
	}

*PROPANTHELINE
*PROPIVERINE
*PSEUDOEPHEDRINE
	if "`f'" == "pseudoephedrine_hydrochloride___triprolidine_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 60 if lower(productname)=="benadryl allergy relief plus decongestant capsules"
		replace mg = 6 if lower(productname)=="dimotane plus oral solution"
		replace ml = 1 if lower(productname)=="dimotane plus oral solution"
		replace mg = 3 if lower(productname)=="dimotane plus paediatric elixir"
		replace ml = 1 if lower(productname)=="dimotane plus paediatric elixir"
		replace mg = 6 if lower(productname)=="galpseud plus linctus"
		replace ml = 1 if lower(productname)=="galpseud plus linctus"
		replace mg = 30 if lower(productname)=="ibuprofen 200mg / pseudoephedrine hydrochloride 30mg tablets"
		replace mg = 60 if lower(productname)=="multi-action actifed 60mg/2.5mg tablets"
		replace mg = 6 if lower(productname)=="multi-action actifed syrup"
		replace ml = 1 if lower(productname)=="multi-action actifed syrup"
		replace mg = 30 if lower(productname)=="nurofen cold and flu tablets"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / chlorphenamine 2mg/5ml oral solution sugar free"
		replace mg = 30 if lower(productname)=="pseudoephedrine 30mg/5ml / triprolidine 1.25mg/5ml oral solution"
		replace ml = 5 if lower(productname)=="pseudoephedrine 30mg/5ml / triprolidine 1.25mg/5ml oral solution"
		replace mg = 60 if lower(productname)=="pseudoephedrine 60mg / acrivastine 8mg capsules"
		replace mg = 60 if lower(productname)=="pseudoephedrine hydrochloride 60mg / triprolidine 2.5mg tablets"
		replace mg = 60 if lower(productname)=="sudafed plus 60mg/2.5mg tablets"
		replace mg = 6 if lower(productname)=="sudafed plus syrup"
		replace ml = 1 if lower(productname)=="sudafed plus syrup"
	}

*QUINIDINE
*RANITIDINE
	if "`f'" == "ranitidine_hydrochloride_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 150 if lower(productname)=="raciran 150 tablets"
		replace mg = 300 if lower(productname)=="raciran 300 tablets"
		replace mg = 150 if lower(productname)=="rantec 150 tablets"
		replace mg = 150 if lower(productname)=="zaedoc 150 tablets"
		replace mg = 75 if lower(productname)=="zantac 75 relief dissolve tablets"
		replace mg = 75 if lower(productname)=="zantac 75 relief tablets"
		replace mg = 75 if lower(productname)=="zantac 75 tablets"
	}

*RISPERIDONE
*SCOPOLAMINE (transdermal issue)
	if "`f'" == "scopolamine_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 0.33 if lower(productname)=="hyoscine 1mg/72hours transdermal patches"
		replace mg = 0.5 if lower(productname)=="scopoderm 1.5mg patches"
		replace mg = 0.5 if lower(productname)=="scopoderm tts 1.5mg patches"
	}

*SELEGILINE
*SOLIFENACIN
	if "`f'" == "solifenacin_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 6 if lower(productname)=="solifenacin 6mg / tamsulosin 400microgram modified-release tablets"
		replace mg = 6 if lower(productname)=="vesomni 6mg/0.4mg modified-release tablets"
	}

*THEOPHYLLINE
	if "`f'" == "theophylline_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 120 if lower(productname)=="franol plus tablets"
		replace mg = 120 if lower(productname)=="franol tablets"
		replace mg = 250 if lower(productname)=="nuelin sa 250 tablets"
	}

*THIORIAZINE
*TIZANIDINE
*TOLTERODINE
*TRAZODONE
*TRIAMTERENE
	if "`f'" == "triamterene_aurum.txt" {
		di "Making tweaks to `f' for combination therapies"
		replace mg = 50 if lower(productname)=="co-triamterzide 50mg/25mg tablets"
		replace mg = 50 if lower(productname)=="dyazide 50mg/25mg tablets"
		replace mg = 50 if lower(productname)=="dytide capsules"
		replace mg = 50 if lower(productname)=="frusene 50mg/40mg tablets"
		replace mg = 50 if lower(productname)=="kalspare tablets"
		replace mg = 50 if lower(productname)=="triam-co 50mg/25mg tablets"
		replace mg = 50 if lower(productname)=="triamaxco 50mg/25mg tablets"
		replace mg = 50 if lower(productname)=="triamterene 50mg / benzthiazide 25mg capsules"
		replace mg = 50 if lower(productname)=="triamterene 50mg / chlortalidone 50mg tablets"
		replace mg = 50 if lower(productname)=="triamterene 50mg / furosemide 40mg tablets"
	}

*TRIFLUROPERAZINE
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

	*CLEAN DAILY DOSE BY REFORMATING THE MG AND ML VALUES
	*CARE WITH THIS PART IF DRUG HAS LOW DOSES, AS IT WILL MAKE MISTAKES IF QTY<DOSE
	gen daily_dose_clean = daily_dose
	/*
	replace daily_dose_clean = (daily_dose/mg) if mg<=daily_dose & ml==.
	replace daily_dose_clean = (daily_dose/ml) if ml!=. & daily_dose>=ml
	*/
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
	gen qty_clean = quantity
	recode qty_clean (0=.)
	summarize qty_clean, detail
	egen p1 = pctile(qty_clean), p(1)
	egen p99 = pctile(qty_clean), p(99)
	replace qty_clean = . if qty_clean < p1
	replace qty_clean = . if qty_clean > p99
	drop p1 p99

	*CLEAN NUMDAYS, 3-56 DAYS
	**MAY CONSIDER THIS AS 3-183 DAYS
	gen numdays_clean = duration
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
	*IMPUTE DURATION USING MEDIAN VALUES
	preserve
	collapse (count) freq=(estimated_duration_clean) (median) median_duration=estimated_duration_clean, by(patid pracid prodcodeid quantity)
	tempfile patdur
	save `patdur'
	restore

	preserve
	collapse (count) freq=(estimated_duration_clean) (median) median_duration_practice=estimated_duration_clean, by(pracid prodcodeid quantity)
	tempfile pracdur
	save `pracdur'
	restore

	preserve
	collapse (median) median_duration_qty=estimated_duration_clean, by(prodcodeid quantity)
	tempfile qtydur
	save `qtydur'
	restore

	preserve
	collapse (median) median_duration_prodcode=estimated_duration_clean, by(prodcodeid)
	tempfile proddur
	save `proddur'
	restore

	merge m:1 patid pracid prodcodeid quantity using `patdur', nogen
	merge m:1 pracid prodcodeid quantity using `pracdur', nogen
	merge m:1 prodcodeid quantity using `qtydur', nogen
	merge m:1 prodcodeid using `proddur', nogen

	gen imputed_duration_median = cond(!missing(median_duration), median_duration, cond(!missing(median_duration_practice), median_duration_practice, cond(!missing(median_duration_qty), median_duration_qty, cond(!missing(median_duration_prodcode), median_duration_prodcode, .))))
	egen imputed_duration_medianmm = median(imputed_duration_median)
	replace imputed_duration_median = imputed_duration_medianmm if imputed_duration_median==.

	*DROP OVERLAPPING PERIODS / not needed if using DDS

	*IMPUTE DAILY DOSE USING MEDIAN
	preserve
	collapse (count) freq=(daily_dose_clean) (median) median_daily_dose=daily_dose_clean, by(patid pracid prodcodeid)
	tempfile patdose
	save `patdose'
	restore

	preserve
	collapse (count) freq=(daily_dose_clean) (median) median_daily_dose_practice=daily_dose_clean, by(pracid prodcodeid)
	tempfile pracdose
	save `pracdose'
	restore

	preserve
	collapse (median) median_daily_dose_prodcode=daily_dose_clean, by(prodcodeid)
	tempfile proddose
	save `proddose'
	restore

	merge m:1 patid pracid prodcodeid using `patdose', nogen
	merge m:1 pracid prodcodeid using `pracdose', nogen
	merge m:1 prodcodeid using `proddose', nogen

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
	merge m:1 prodcodeid drugname using "S:\CALIBER_21_000660\2025 Analyses\Anticholinergic Scales\DDD_references\ddds-aurum-corrected.dta"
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
	keep patid drugname drugtype defined_onedaily_doses defined_totaldaily_doses mg mgcomb ml daily_dose_mg imputed_daily_dose_median imputed_duration_median prn qty_clean productname ddd ddd_clean prodcodeid startdate totalmgs
	save "S:/CALIBER_21_000660/2025 Analyses/Descriptives Paper/results-aug-2025/drug_csvs/drug_specific_ddds/sensecheck/aurum/`base'.dta", replace
	restore
	
}

	*DEPOT DRUGS
	if "`f'" == "fluphenazine_hydrochloride_aurum.txt" | "haloperidol_aurum.txt" | "paliperidone_aurum.txt" | "risperidone_aurum.txt" | "baclofen_aurum.txt" {
		di "Adjusting depot doses for `f'"
		replace defined_totaldaily_doses = defined_onedaily_doses if drugtype="parentral"
	}
