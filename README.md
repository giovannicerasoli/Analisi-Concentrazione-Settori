# Analisi degli indici di concentrazione nei settori Costruzioni ed Attività Immobiliare

## Descrizione del progetto

Questo progetto è stato realizzato per il corso di **Economia e Dinamica Industriale** presso l’Università degli Studi di Milano-Bicocca, anno accademico 2025/2026.

L’obiettivo dello studio è analizzare l’evoluzione della concentrazione di mercato nei settori delle costruzioni e delle attività immobiliari in Italia nel periodo 2015-2024, valutando la relazione tra struttura di mercato e performance economiche delle imprese.

L’analisi considera sia l’evoluzione degli indici di concentrazione sia alcuni indicatori di redditività aziendale, con particolare attenzione agli effetti del contesto economico e sociale, tra cui la pandemia da COVID-19 e le politiche pubbliche di incentivo al settore.

## Obiettivo della ricerca

L’obiettivo principale è studiare se e in che modo la concentrazione di mercato influenzi le performance economiche delle imprese italiane appartenenti ai settori analizzati.

In particolare, il progetto si propone di:

- analizzare l’evoluzione della concentrazione di mercato tra il 2015 e il 2024;
- confrontare i diversi settori appartenenti al comparto costruzioni e immobiliare;
- valutare la relazione tra indici di concentrazione e performance aziendale;
- individuare eventuali differenze tra settori più frammentati e settori più concentrati;
- interpretare i risultati alla luce dei principali cambiamenti economici e sociali del periodo.

## Settori analizzati

Lo studio considera quattro settori classificati secondo la codifica **NACE Rev. 2**:

### NACE 41 - Costruzione di edifici

Include lo sviluppo di progetti immobiliari e la costruzione di edifici residenziali e non residenziali.

### NACE 42 - Ingegneria civile

Comprende la costruzione di strade, ferrovie, infrastrutture e altre opere di ingegneria civile.

### NACE 43 - Lavori di costruzione specializzati

Include attività come demolizione, preparazione del cantiere, installazione di impianti elettrici e idraulici, completamento e finitura degli edifici.

### NACE 68 - Attività immobiliari

Comprende la compravendita di beni immobili propri, l’affitto e la gestione di immobili propri o in locazione e le attività immobiliari per conto terzi.

## Periodo e area geografica

- **Periodo di analisi:** 2015-2024
- **Area geografica:** Italia
- **Fonte dati:** Database AIDA
- **Variabili chiave:** Dipendenti e ricavi

## Dataset

I dati sono stati estratti dal database **AIDA - Analisi Informatizzata delle Aziende Italiane**.

Sono stati applicati specifici criteri di selezione e pulizia del dataset:

- disponibilità dei bilanci nel periodo 2015-2024;
- selezione di imprese con almeno 50 dipendenti;
- inclusione di imprese medie e grandi;
- pulizia degli outlier relativi a ricavi e dipendenti tramite il 1° e il 99° percentile;
- esclusione di un caso anomalo relativo alla variabile EBITDA/Vendite.

Il dataset finale è composto da **2566 osservazioni**.

## Variabili utilizzate

Le variabili considerate nello studio possono essere suddivise in tre gruppi principali.

### Variabili informative

- Settore NACE
- Anno
- Numero di imprese
- Numero di dipendenti
- Ricavi totali

### Indici di performance aziendale

- ROS - Return on Sales
- ROA - Return on Assets
- ROE - Return on Equity
- EBITDA/Vendite

### Variabili di controllo

- Debt/Equity Ratio
- Totale debiti
- Capitale sociale
- Altre variabili economico-finanziarie utili per controllare le differenze strutturali tra imprese

## Indici di concentrazione utilizzati

Per misurare il grado di concentrazione dei settori sono stati utilizzati diversi indicatori.

### CR(k)

L’indice CR(k) misura la quota di mercato detenuta dalle prime k imprese del settore.

Nel progetto viene considerato in particolare il **CR4**, cioè la quota detenuta dalle quattro maggiori imprese.

### HHI - Herfindahl-Hirschman Index

L’indice HHI è calcolato come somma dei quadrati delle quote di mercato di tutte le imprese presenti nel settore.

Valori più elevati dell’indice indicano una maggiore concentrazione del mercato.

### Indice di Gini

L’indice di Gini misura il grado di disuguaglianza nella distribuzione di una variabile aziendale, come ricavi o dipendenti.

Valori più alti indicano una distribuzione più diseguale e quindi una maggiore concentrazione.

### Curva di Lorenz

La curva di Lorenz è stata utilizzata per rappresentare graficamente il grado di concentrazione.

Maggiore è la distanza della curva dalla diagonale di perfetta uguaglianza, maggiore è il livello di concentrazione.

## Indicatori di performance

Per valutare la performance economica delle imprese sono stati utilizzati i seguenti indicatori.

### ROS - Return on Sales

Misura la percentuale di profitto generato per ogni unità di vendita.

### ROA - Return on Assets

Misura la capacità dell’impresa di generare profitto utilizzando il totale delle attività disponibili.

### ROE - Return on Equity

Misura il rendimento del capitale proprio, cioè quanto profitto viene generato rispetto al capitale investito dagli azionisti.

### EBITDA/Vendite

Misura la redditività operativa dell’impresa prima di considerare oneri finanziari, imposte, ammortamenti e svalutazioni.

## Metodologia

L’analisi empirica è stata condotta attraverso modelli panel, con l’obiettivo di valutare la relazione tra concentrazione di mercato e performance aziendale.

Sono stati stimati modelli:

- senza variabili di controllo;
- con variabili di controllo;
- a effetti fissi;
- a effetti casuali.

Per selezionare e valutare i modelli sono stati utilizzati diversi test econometrici.

### Test di Hausman

Utilizzato per confrontare modelli a effetti fissi e modelli a effetti casuali.

### Test Breusch-Pagan

Utilizzato per valutare la preferibilità del modello panel rispetto al modello OLS.

### Test di Wooldridge

Utilizzato per verificare la presenza di autocorrelazione nei modelli panel.

### Test Breusch-Pagan per eteroschedasticità

Utilizzato per verificare la presenza di eteroschedasticità nei residui del modello.

## Analisi descrittiva

L’analisi descrittiva ha evidenziato una numerosità delle imprese sostanzialmente stabile nel tempo, accompagnata da una crescita significativa dei dipendenti e dei ricavi nel settore delle costruzioni.

Dal punto di vista delle performance, si osservano alcune dinamiche rilevanti:

- calo degli indicatori nel 2020, in corrispondenza della pandemia da COVID-19;
- ripresa nel periodo 2021-2023, anche grazie agli incentivi pubblici e al Superbonus;
- nuova flessione nel 2024, collegata al progressivo termine delle politiche di sostegno;
- performance mediamente inferiori per il settore delle attività immobiliari.

## Risultati sugli indici di concentrazione

L’analisi degli indici CR4, HHI e Gini mostra alcune differenze rilevanti tra i settori.

In particolare:

- i settori della costruzione di edifici e dei lavori di costruzione specializzati risultano più frammentati;
- l’ingegneria civile e le attività immobiliari mostrano livelli di concentrazione più elevati;
- nel tempo si osserva una riduzione della disuguaglianza nella distribuzione di alcune variabili aziendali.

## Risultati econometrici

I risultati mostrano una relazione negativa tra concentrazione di mercato e performance aziendale.

In generale, una maggiore concentrazione risulta associata a una minore performance economica delle imprese.

Tra gli indici considerati, l’indice di Gini emerge come il miglior predittore, mostrando il valore di R² più elevato.

## Selezione dei modelli

Sulla base del test di Hausman, i modelli preferiti sono risultati i seguenti:

| Variabile dipendente | Modello preferito |
|---|---|
| ROS | Effetti casuali |
| ROE | Effetti casuali |
| ROA | Effetti casuali |
| EBITDA/Vendite | Effetti fissi |

## Diagnostica dei modelli

La diagnostica ha evidenziato:

- presenza di autocorrelazione secondo il test di Wooldridge;
- assenza di eteroschedasticità secondo il test Breusch-Pagan;
- possibilità che, in alcuni casi, il modello OLS possa essere preferibile rispetto ai modelli panel.

Questi risultati suggeriscono la necessità di sviluppare modelli più robusti nelle analisi future, correggendo in particolare il problema dell’autocorrelazione.

## Principali evidenze

Le principali evidenze emerse dallo studio sono:

1. Il settore delle costruzioni risulta strutturalmente frammentato.
2. Le attività immobiliari mostrano una maggiore tendenza alla concentrazione.
3. Il periodo COVID-19 ha prodotto un calo significativo delle performance nel 2020.
4. Gli incentivi pubblici hanno favorito una ripresa tra il 2021 e il 2023.
5. La fine delle politiche di sostegno ha contribuito alla flessione osservata nel 2024.
6. Gli indici di concentrazione mostrano un impatto negativo sulle performance aziendali.
7. L’indice di Gini risulta particolarmente informativo nella spiegazione delle performance.

## Conclusioni

Lo studio evidenzia come la struttura di mercato sia un elemento rilevante per comprendere le performance economiche delle imprese nei settori delle costruzioni e delle attività immobiliari.

I risultati suggeriscono che una maggiore concentrazione non si traduce necessariamente in migliori performance, ma al contrario può essere associata a risultati economici inferiori.

Il settore delle costruzioni appare ancora caratterizzato da un’elevata frammentazione, mentre le attività immobiliari mostrano dinamiche più orientate alla concentrazione.

Il contesto economico e istituzionale ha avuto un ruolo importante nell’evoluzione del settore, soprattutto durante e dopo la pandemia da COVID-19. Le politiche pubbliche di incentivo hanno contribuito alla ripresa del periodo 2021-2023, mentre il loro progressivo esaurimento sembra aver inciso negativamente sulle performance del 2024.

## Sviluppi futuri

Possibili sviluppi futuri dell’analisi includono:

- sviluppo di modelli econometrici più robusti;
- correzione dell’autocorrelazione;
- confronto più approfondito tra modelli panel e modelli OLS;
- ampliamento delle variabili di controllo;
- analisi del ruolo della trasparenza e della legalità nei settori analizzati;
- approfondimento delle differenze tra sottosettori.

## Autori

- Giovanni Giacomo Cerasoli
- Federico Perina

## Corso

Economia e Dinamica Industriale  
Università degli Studi di Milano-Bicocca  
Anno Accademico 2025/2026
