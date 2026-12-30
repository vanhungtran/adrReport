# Drug catalog grouped by therapeutic category

A curated catalogue of drugs (generic names) mapped to therapeutic
categories (roughly following ATC level-2/3 groupings). Used by the
dashboard to let users first pick a category and then the drugs within
it, and by the report/analysis to annotate results with drug class.

## Usage

``` r
drug_catalog()
```

## Value

A `data.frame` with columns `drug` and `category`.

## Examples

``` r
drug_catalog()
#>                    drug                       category
#> 1               aspirin                         NSAIDs
#> 2             ibuprofen                         NSAIDs
#> 3              naproxen                         NSAIDs
#> 4            diclofenac                         NSAIDs
#> 5             celecoxib                         NSAIDs
#> 6          indomethacin                         NSAIDs
#> 7             ketorolac                         NSAIDs
#> 8             meloxicam                         NSAIDs
#> 9         acetaminophen                     Analgesics
#> 10             tramadol                     Analgesics
#> 11            oxycodone                     Analgesics
#> 12             morphine                     Analgesics
#> 13            metformin                  Antidiabetics
#> 14              insulin                  Antidiabetics
#> 15            glipizide                  Antidiabetics
#> 16          sitagliptin                  Antidiabetics
#> 17        empagliflozin                  Antidiabetics
#> 18        dapagliflozin                  Antidiabetics
#> 19          semaglutide                  Antidiabetics
#> 20         atorvastatin                        Statins
#> 21          simvastatin                        Statins
#> 22         rosuvastatin                        Statins
#> 23          pravastatin                        Statins
#> 24            ezetimibe                        Statins
#> 25           amlodipine              Antihypertensives
#> 26           lisinopril              Antihypertensives
#> 27           metoprolol              Antihypertensives
#> 28             losartan              Antihypertensives
#> 29            valsartan              Antihypertensives
#> 30  hydrochlorothiazide              Antihypertensives
#> 31             atenolol              Antihypertensives
#> 32           furosemide                      Diuretics
#> 33       spironolactone                      Diuretics
#> 34           bumetanide                      Diuretics
#> 35             warfarin                 Anticoagulants
#> 36          rivaroxaban                 Anticoagulants
#> 37             apixaban                 Anticoagulants
#> 38           dabigatran                 Anticoagulants
#> 39           enoxaparin                 Anticoagulants
#> 40              heparin                 Anticoagulants
#> 41          clopidogrel                  Antiplatelets
#> 42           ticagrelor                  Antiplatelets
#> 43            prasugrel                  Antiplatelets
#> 44         dipyridamole                  Antiplatelets
#> 45           omeprazole         Proton pump inhibitors
#> 46         pantoprazole         Proton pump inhibitors
#> 47         esomeprazole         Proton pump inhibitors
#> 48         lansoprazole         Proton pump inhibitors
#> 49           prednisone                Corticosteroids
#> 50        dexamethasone                Corticosteroids
#> 51   methylprednisolone                Corticosteroids
#> 52       hydrocortisone                Corticosteroids
#> 53         methotrexate      DMARDs/Immunosuppressants
#> 54         azathioprine      DMARDs/Immunosuppressants
#> 55         cyclosporine      DMARDs/Immunosuppressants
#> 56        mycophenolate      DMARDs/Immunosuppressants
#> 57          leflunomide      DMARDs/Immunosuppressants
#> 58   hydroxychloroquine      DMARDs/Immunosuppressants
#> 59           adalimumab             Anti-TNF biologics
#> 60           infliximab             Anti-TNF biologics
#> 61           etanercept             Anti-TNF biologics
#> 62         certolizumab             Anti-TNF biologics
#> 63            golimumab             Anti-TNF biologics
#> 64            dupilumab         Interleukin inhibitors
#> 65         tralokinumab         Interleukin inhibitors
#> 66         lebrikizumab         Interleukin inhibitors
#> 67          nemolizumab         Interleukin inhibitors
#> 68          secukinumab         Interleukin inhibitors
#> 69          ustekinumab         Interleukin inhibitors
#> 70          tocilizumab         Interleukin inhibitors
#> 71           brodalumab         Interleukin inhibitors
#> 72           ixekizumab         Interleukin inhibitors
#> 73         risankizumab         Interleukin inhibitors
#> 74         upadacitinib                 JAK inhibitors
#> 75          abrocitinib                 JAK inhibitors
#> 76          tofacitinib                 JAK inhibitors
#> 77          baricitinib                 JAK inhibitors
#> 78          ruxolitinib                 JAK inhibitors
#> 79           filgotinib                 JAK inhibitors
#> 80        pembrolizumab          Checkpoint inhibitors
#> 81            nivolumab          Checkpoint inhibitors
#> 82           ipilimumab          Checkpoint inhibitors
#> 83         atezolizumab          Checkpoint inhibitors
#> 84           durvalumab          Checkpoint inhibitors
#> 85          trastuzumab Oncology monoclonal antibodies
#> 86            rituximab Oncology monoclonal antibodies
#> 87          bevacizumab Oncology monoclonal antibodies
#> 88            cetuximab Oncology monoclonal antibodies
#> 89           pertuzumab Oncology monoclonal antibodies
#> 90           vancomycin                    Antibiotics
#> 91        ciprofloxacin                    Antibiotics
#> 92         levofloxacin                    Antibiotics
#> 93          amoxicillin                    Antibiotics
#> 94           penicillin                    Antibiotics
#> 95         azithromycin                    Antibiotics
#> 96          ceftriaxone                    Antibiotics
#> 97            meropenem                    Antibiotics
#> 98          oseltamivir                     Antivirals
#> 99           remdesivir                     Antivirals
#> 100           acyclovir                     Antivirals
#> 101        nirmatrelvir                     Antivirals
#> 102          sertraline                Antidepressants
#> 103          fluoxetine                Antidepressants
#> 104        escitalopram                Antidepressants
#> 105         venlafaxine                Antidepressants
#> 106          duloxetine                Antidepressants
#> 107           bupropion                Antidepressants
#> 108          citalopram                Antidepressants
#> 109          quetiapine                 Antipsychotics
#> 110          olanzapine                 Antipsychotics
#> 111         risperidone                 Antipsychotics
#> 112        aripiprazole                 Antipsychotics
#> 113          alprazolam          Anxiolytics/Sedatives
#> 114            diazepam          Anxiolytics/Sedatives
#> 115           lorazepam          Anxiolytics/Sedatives
#> 116            zolpidem          Anxiolytics/Sedatives
#> 117          gabapentin                Anticonvulsants
#> 118          pregabalin                Anticonvulsants
#> 119       carbamazepine                Anticonvulsants
#> 120       levetiracetam                Anticonvulsants
#> 121         lamotrigine                Anticonvulsants
#> 122       valproic acid                Anticonvulsants
#> 123          cetirizine                 Antihistamines
#> 124          loratadine                 Antihistamines
#> 125     diphenhydramine                 Antihistamines
#> 126        fexofenadine                 Antihistamines
#> 127           albuterol                    Asthma/COPD
#> 128          salmeterol                    Asthma/COPD
#> 129         montelukast                    Asthma/COPD
#> 130         ipratropium                    Asthma/COPD
#> 131         fluticasone                    Asthma/COPD
#> 132          budesonide                    Asthma/COPD
#> 133       levothyroxine                        Thyroid
#> 134         methimazole                        Thyroid
#> 135    propylthiouracil                        Thyroid
```
