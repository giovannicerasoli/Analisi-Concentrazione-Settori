### 1. Pacchetti necessari:--------------------------------------------------------
library(openxlsx)
library(dplyr)
library(tidyr)
library(ggplot2)
library(plotly)
library(ineq)
library(knitr)
library(corrplot)
library(plm)
library(lmtest)
library(car)
library(stargazer)
library(readxl)
library(kableExtra)

setwd("C:/Users/ceras/OneDrive/Giogiò/UniMIB/Economia e Dinamica Industriale/ugolini/progetto")

### 2. Sistemazione dati:----------------------------------------------------------
dati = read.xlsx("Aida_41_42_43_68.xlsx", sheet = 2) # dati per settori 41, 42, 43 e 68

Settori = read.xlsx("Settori_Industriali.xlsx", sheet = 1) # classificazione settoriale
print(Settori)

dati[dati == "n.d."] = NA # sostituzione dei valori "n.d." con NA

dati = dati[,-c(1, 6)] # rimozione delle colonne X1 e ragione.sociale, che era duplicata

# Pulizia nomi colonne
colnames(dati) = gsub("\\.\\.", "_", colnames(dati))
colnames(dati) = gsub("\\.", "_", colnames(dati))
colnames(dati) = gsub("%", "Anno", colnames(dati))
colnames(dati) = gsub("/", "_", colnames(dati))
colnames(dati) = gsub("[()]", "", colnames(dati))

# Trasformazione dei suffissi temporali
colnames(dati) = gsub("(?<!_Anno)_([0-9]{4})", "_Anno_\\1", colnames(dati), perl = TRUE)

# Rimozione di colonne non necessarie
dati = dati %>% select(-contains("Ultimo_anno"))
dati = dati %>% select(-contains("corrente"))
dati = dati %>% select(-contains("estimato"))
dati = dati %>% select(-contains("Chiusura_bilancio"))

# Aggiunta di una colonna con i primi due caratteri del codice NACE
dati$NACE_Rev_2_first_two = substr(dati$NACE_Rev_2, 1, 2)

# Ordinamento dei dati in base alla nuova colonna
dati = dati[order(dati$NACE_Rev_2_first_two), ]

# Calcolo del rapporto ricavi/dipendenti per valutare casi anomali:
rpd.fun = function(dati, anni){
  rpd = numeric()
  n = nrow(dati)
  for (i in seq_len(n)) {
    for (y in anni) {
      ricavi = dati[i, paste0("Ricavi_delle_vendite_migl_EUR_Anno_", y)]
      dip = dati[i, paste0("Dipendenti_Anno_", y)]
      if (!is.na(ricavi) && !is.na(dip) && dip > 0) {
        rpd[i] = as.numeric(ricavi) / as.numeric(dip)
        break  # appena trovato l'anno valido, esce
      }
    }
  }
  return (rpd)
}
dati$ricavi_per_dipendente = rpd.fun(dati, 2024:2015)

### Rimozione dei casi anomali
which(is.na(dati$ricavi_per_dipendente)) # controllo che non ci siano NA

summary(dati[dati$NACE_Rev_2_first_two == 41, "ricavi_per_dipendente"]) # costruzione di edifici
summary(dati[dati$NACE_Rev_2_first_two == 42, "ricavi_per_dipendente"]) # ingegneria civile
summary(dati[dati$NACE_Rev_2_first_two == 43, "ricavi_per_dipendente"]) # lavori di costruzione specializzati
summary(dati[dati$NACE_Rev_2_first_two == 68, "ricavi_per_dipendente"]) # attività immobiliari

quantili = matrix(nrow = 4, ncol = 4)
colnames(quantili) = c("q1", "q99", "l1", "l99")
rownames(quantili) = c(41, 42, 43, 68)

for(i in c(41, 42, 43, 68)){
  quantili[as.character(i), 1] = quantile(dati[dati$NACE_Rev_2_first_two == i, "ricavi_per_dipendente"], 0.01)
  quantili[as.character(i), 3] = length(which(dati[dati$NACE_Rev_2_first_two == i, "ricavi_per_dipendente"] < quantili[as.character(i),1]))
  quantili[as.character(i), 2] = quantile(dati[dati$NACE_Rev_2_first_two == i, "ricavi_per_dipendente"], 0.99)
  quantili[as.character(i), 4] = length(which(dati[dati$NACE_Rev_2_first_two == i, "ricavi_per_dipendente"] > quantili[as.character(i),2] ))
}

# Rimozione delle oss. con ricavi/dipendenti nelle code all'1%
dati <- dati %>%
  filter(
    (NACE_Rev_2_first_two == 41 &
       ricavi_per_dipendente > quantili[1,1] &
       ricavi_per_dipendente < quantili[1,2]) |
      
    (NACE_Rev_2_first_two == 42 &
         ricavi_per_dipendente > quantili[2,1] &
         ricavi_per_dipendente < quantili[2,2]) |
      
    (NACE_Rev_2_first_two == 43 &
         ricavi_per_dipendente > quantili[3,1] &
         ricavi_per_dipendente < quantili[3,2]) |
      
    (NACE_Rev_2_first_two == 68 &
         ricavi_per_dipendente > quantili[4,1] &
         ricavi_per_dipendente < quantili[4,2])
  )

dati = dati %>%
  select(-ricavi_per_dipendente) # elimino la variabile, non piu utile

# imputo come NA valore anomalo di EBITDA/vendite
print(sort(as.numeric(dati[which(dati$NACE_Rev_2_first_two == 68),]$EBITDA_Vendite_Anno_2017)))
which(as.numeric(dati[which(dati$NACE_Rev_2_first_two == 68),]$EBITDA_Vendite_Anno_2017) < -900)
dati[2525,]$EBITDA_Vendite_Anno_2017 = NA

write.xlsx(dati, "dati_finali.xlsx") # salvataggio dei dati trasformati

# Suddivisione del dataset in una lista di data frame basati sul codice NACE
lista_dataset = split(dati, paste0("NACE_", dati$NACE_Rev_2_first_two))

# Trasformazione in panel data
lista_panel = lapply(lista_dataset, function(df) {
  df %>%
    pivot_longer(
      cols = matches("(_Anno_)\\d{4}$"),     # seleziona colonne con "_Anno_" seguito da 4 cifre
      names_to = c("Variabile", "Anno"),        # crea le colonne "Variabile" e "Anno"
      names_pattern = "(.*)_(?:Anno)_(\\d{4})", # estrai nome variabile e anno
      values_to = "Valore"
    ) %>%
    pivot_wider(
      names_from = Variabile,                   # trasforma "Variabile" in colonne
      values_from = Valore                      # usa i valori corrispondenti
    )
})

str(lista_panel[[1]])   # mostra la struttura del primo dataset
head(lista_panel[[1]])

### 3. Analisi di concentrazione con la variabile Dipendenti:----------------------
calcola_indici_dipendenti = function(df) { # funzione per calcolare gli indici di concentrazione
  df = df %>%
    mutate(Dipendenti = as.numeric(Dipendenti)) %>%  # conversione a numerico
    filter(!is.na(Dipendenti))                       # rimuove righe con NA
  
  indici = df %>% # calcolo degli indici per ciascun anno
    group_by(Anno) %>%  # raggruppa i dati per anno
    summarize(
      CR4 = sum(sort(Dipendenti, decreasing = TRUE)[1:4]) / sum(Dipendenti) * 100, # CR4
      HHI = sum((Dipendenti / sum(Dipendenti))^2) * 10000,                         # HHI
      Gini = ineq(Dipendenti, type = "Gini"),                                      # Indice di Gini
    )
  
  return(indici)
}

# Calcolo degli indici per ciascun dataset nella lista
lista_indici_dipendenti = lapply(lista_panel, calcola_indici_dipendenti)

# Assegna un nome significativo ai risultati
names(lista_indici_dipendenti) = paste0("Indice_", names(lista_panel))

# Visualizza la struttura della lista risultante
str(lista_indici_dipendenti)    

### Preparazione dei dati per il grafico
# Combina i dataset in un unico data frame, aggiungendo un identificatore per ciascun settore
df_indici = bind_rows(lista_indici_dipendenti, .id = "Name")

# Unione delle informazioni sui settori
df_indici = df_indici %>%
  left_join(Settori, by = "Name")  # Assicurati che "Settori" abbia una colonna "Name" corrispondente

# Trasformazione della colonna Anno in formato Data
df_indici = df_indici %>%
  mutate(Anno = as.Date(paste0(Anno, "-01-01")))

# Grafici di serie temporali per indici di concentrazione
### Grafico per CR4
p1 = ggplot(df_indici, aes(x = Anno, y = CR4, color = Settore)) +
  geom_line(size = 1) +   # linee per le serie temporali
  geom_point(size = 2) +  # punti per gli anni
  labs(title = "Serie Temporale dell'Indice CR4 per Settore (dipendenti)", x = "Anno", y = "CR4 (%)") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))  # legenda in due colonne per leggibilità

# Visualizza il grafico CR4 come interattivo
ggplotly(p1)

# Estrazione delle imprese che compongono il C4 (top 4 per dipendenti)
estrai_dipendenti_C4 <- function(df, settore_nome) {
  df %>%
    mutate(Dipendenti = as.numeric(Dipendenti)) %>%
    filter(!is.na(Dipendenti)) %>%
    group_by(Anno) %>%
    arrange(desc(Dipendenti), .by_group = TRUE) %>%
    slice_head(n = 4) %>%                      # top 4 imprese
    mutate(
      Rank_C4 = row_number(),
      Settore = settore_nome
    ) %>%
    ungroup() %>%
    select(Settore, Anno, Rank_C4, Ragione_sociale, Dipendenti)
}

# Applica la funzione a tutti i settori
df_dipendenti_C4 <- purrr::imap_dfr(
  lista_panel,
  ~ estrai_dipendenti_C4(.x, settore_nome = .y)
)

# Aggiunge il nome leggibile del settore
df_dipendenti_C4 <- df_dipendenti_C4 %>%
  left_join(Settori, by = c("Settore" = "NACE")) %>%
  arrange(Settore, Anno, Rank_C4)

df_C4_layout_dip <- df_dipendenti_C4 %>%
  mutate(
    Anno = if (inherits(Anno, "Date")) format(Anno, "%Y") else as.character(Anno),
    cella = Ragione_sociale   
  ) %>%
  select(Settore, Settore.y, Rank_C4, Anno, cella) %>%
  pivot_wider(
    names_from = Anno,
    values_from = cella
  ) %>%
  arrange(Settore, Rank_C4)

# rinomino colonne
df_C4_layout_dip <- df_C4_layout_dip %>%
  rename(NACE = Settore) %>%
  rename(Settore = Settore.y)

# costruisco un dataframe con le presenze nel C4 negli anni
df_C4_long_dip <- df_C4_layout_dip %>%
  pivot_longer(
    cols = -Rank_C4,
    names_to = "Anno",
    values_to = "Ragione_sociale"
  ) %>%
  filter(!is.na(Ragione_sociale))   # tiene solo gli anni in cui è nel C4

### imprese che finiscono nel CR4 ogni anno
df_presenze_C4_dip <- df_C4_layout_dip %>%
  pivot_longer(
    cols = matches("^\\d{4}$"),      
    names_to = "Anno",
    values_to = "Ragione_sociale"
  ) %>%
  filter(!is.na(Ragione_sociale), Ragione_sociale != "") %>%  # tiene solo presenze effettive
  group_by(NACE, Settore, Ragione_sociale) %>%
  summarise(
    N_anni_C4 = n(),
    Anni = paste(sort(unique(as.integer(Anno))), collapse = ", "),
    .groups = "drop"
  ) %>%
  arrange(NACE, desc(N_anni_C4), Ragione_sociale)

### Grafico per HHI
p2 = ggplot(df_indici, aes(x = Anno, y = HHI, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(title = "Serie Temporale dell'Indice HHI per Settore (dipendenti)",
       x = "Anno", y = "Indice HHI") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

# Visualizza il grafico HHI come interattivo
ggplotly(p2)

# Conteggio imprese utilizzate nel calcolo dell'HHI (cioè numero imprese per anno)
conteggio_imprese_HHI_dip <- function(df, settore_nome) {
  df %>%
    mutate(Dipendenti = as.numeric(Dipendenti)) %>%
    filter(!is.na(Dipendenti)) %>%
    group_by(Anno) %>%
    summarise(
      N_imprese_HHI = n(),
      Tot_dipendenti = sum(Dipendenti, na.rm = TRUE),
      Settore = settore_nome,
      .groups = "drop"
    )
}

df_N_HHI_dip <- purrr::imap_dfr(
  lista_panel,
  ~ conteggio_imprese_HHI_dip(.x, settore_nome = .y)
)

df_N_HHI_dip <- df_N_HHI_dip %>%
  left_join(Settori, by = c("Settore" = "NACE")) %>%
  arrange(Settore, Anno)

# rinomino colonne
df_N_HHI_dip <- df_N_HHI_dip %>%
  rename(NACE = Settore) %>%
  rename(Settore = Settore.y)

# Se Anno è "2015" o 2015 lo trasformo in Date come negli altri grafici
df_N_HHI_plot_dip <- df_N_HHI_dip %>%
  mutate(Anno = as.Date(paste0(as.character(Anno), "-01-01")))

# Grafico numerosità imprese usate nell'HHI
p_hhi_n_dip <- ggplot(df_N_HHI_plot_dip, aes(x = Anno, y = N_imprese_HHI, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(
    title = "Serie Temporale della Numerosità di Imprese usate nel calcolo HHI (dipendenti)",
    x = "Anno",
    y = "Numero imprese (HHI)"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

ggplotly(p_hhi_n_dip)

# Grafico totale dipendenti nell'HHI
p_hhi_dip <- ggplot(df_N_HHI_plot_dip, aes(x = Anno, y = Tot_dipendenti, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(
    title = "Serie Temporale della Numerosità di dipendenti usate nel calcolo HHI",
    x = "Anno",
    y = "Numero dipendenti (HHI)"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

ggplotly(p_hhi_dip)

### Grafico per Gini
p3 = ggplot(df_indici, aes(x = Anno, y = Gini, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(title = "Serie Temporale dell'Indice di Gini per Settore (dipendenti)",
       x = "Anno", y = "Indice di Gini") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

# Visualizza il grafico Gini come interattivo
ggplotly(p3)

### Curve di Lorenz
# Definizione della funzione
calcola_lorenz_per_anno = function(df, nome_df) {
  anni = unique(df$Anno) # elenco degli anni unici
  for (anno in anni) {
    dati_anno = df %>% filter(Anno == anno) %>% pull(Dipendenti) # filtra i dati per l'anno corrente
    plot( # traccia la curva di Lorenz per l'anno
      Lc(dati_anno), 
      main = paste("Curva di Lorenz -", nome_df, "Anno", anno),
      xlab = "Percentuale cumulativa delle imprese",
      ylab = "Percentuale cumulativa dei dipendenti",
      col = "blue", lwd = 2
    )
    abline(0, 1, col = "red", lty = 2, lwd = 2) # aggiungi la linea di perfetta uguaglianza
  }
}

par(mfrow = c(2, 5))
# Applica la funzione a ciascun dataset nella lista
lapply(names(lista_panel), function(nome) {
  calcola_lorenz_per_anno(lista_panel[[nome]], nome)
})
par(mfrow = c(1, 1))

### 4. Analisi di concentrazione con la variabile ricavi delle vendite:------------
calcola_indici_ricavi = function(df) { # funzione per calcolare gli indici di concentrazione
  df = df %>%
    mutate(Ricavi_delle_vendite_migl_EUR = as.numeric(Ricavi_delle_vendite_migl_EUR)) %>%
    filter(!is.na(Ricavi_delle_vendite_migl_EUR))
  
  indici = df %>% # calcolo degli indici per ciascun anno
    group_by(Anno) %>%
    summarize(
      CR4 = sum(sort(Ricavi_delle_vendite_migl_EUR, decreasing = TRUE)[1:4]) / sum(Ricavi_delle_vendite_migl_EUR) * 100,
      HHI = sum((Ricavi_delle_vendite_migl_EUR / sum(Ricavi_delle_vendite_migl_EUR))^2) * 10000,
      Gini = ineq(Ricavi_delle_vendite_migl_EUR, type = "Gini")
    )
  return(indici)
}

# Calcolo degli indici per ciascun dataset nella lista
lista_indici_ricavi = lapply(lista_panel, calcola_indici_ricavi)

# Assegna un nome significativo ai risultati
names(lista_indici_ricavi) = paste0("Indice_", names(lista_panel))

# Visualizza la struttura della lista risultante
str(lista_indici_ricavi)    

### Preparazione dei Dati per il Grafico

# Combina i dataset in un unico data frame, aggiungendo un identificatore per ciascun settore
df_indici = bind_rows(lista_indici_ricavi, .id = "Name")

# Unisce le informazioni sui settori
df_indici = df_indici %>%
  left_join(Settori, by = "Name")

# Trasforma la colonna Anno in formato Data
df_indici = df_indici %>%
  mutate(Anno = as.Date(paste0(Anno, "-01-01")))

# Grafici di serie temporali per indici di concentrazione
### Grafico per CR4
p4 = ggplot(df_indici, aes(x = Anno, y = CR4, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(title = "Serie Temporale dell'Indice CR4 per Settore (ricavi)",
       x = "Anno", y = "CR4 (%)") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

# Visualizza il grafico CR4 come interattivo
ggplotly(p4)

estrai_ricavi_C4 <- function(df, settore_nome) {
  df %>%
    mutate(Ricavi_delle_vendite_migl_EUR = as.numeric(Ricavi_delle_vendite_migl_EUR)) %>%
    filter(!is.na(Ricavi_delle_vendite_migl_EUR)) %>%
    group_by(Anno) %>%
    arrange(desc(Ricavi_delle_vendite_migl_EUR), .by_group = TRUE) %>%
    slice_head(n = 4) %>%                      # top 4 imprese
    mutate(
      Rank_C4 = row_number(),
      Settore = settore_nome
    ) %>%
    ungroup() %>%
    select(Settore, Anno, Rank_C4, Ragione_sociale, Ricavi_delle_vendite_migl_EUR)
}


# Applica la funzione a tutti i settori
df_ricavi_C4 <- purrr::imap_dfr(
  lista_panel,
  ~ estrai_ricavi_C4(.x, settore_nome = .y)
)

# Aggiunge il nome leggibile del settore
df_ricavi_C4 <- df_ricavi_C4 %>%
  left_join(Settori, by = c("Settore" = "NACE")) %>%
  arrange(Settore, Anno, Rank_C4)

df_C4_layout_ric <- df_ricavi_C4 %>%
  mutate(
    Anno = if (inherits(Anno, "Date")) format(Anno, "%Y") else as.character(Anno),
    cella = Ragione_sociale   
  ) %>%
  select(Settore, Settore.y, Rank_C4, Anno, cella) %>%
  pivot_wider(
    names_from = Anno,
    values_from = cella
  ) %>%
  arrange(Settore, Rank_C4)

# rinomino colonne
df_C4_layout_ric <- df_C4_layout_ric %>%
  rename(NACE = Settore) %>%
  rename(Settore = Settore.y)

# costruisco un dataframe con le presenze nel C4 negli anni
df_C4_long_ric <- df_C4_layout_ric %>%
  pivot_longer(
    cols = -Rank_C4,
    names_to = "Anno",
    values_to = "Ragione_sociale"
  ) %>%
  filter(!is.na(Ragione_sociale))   # tiene solo gli anni in cui è nel C4

df_presenze_C4_ric <- df_C4_layout_ric %>%
  pivot_longer(
    cols = matches("^\\d{4}$"),      
    names_to = "Anno",
    values_to = "Ragione_sociale"
  ) %>%
  filter(!is.na(Ragione_sociale), Ragione_sociale != "") %>%  # tiene solo presenze effettive
  group_by(NACE, Settore, Ragione_sociale) %>%
  summarise(
    N_anni_C4 = n(),
    Anni = paste(sort(unique(as.integer(Anno))), collapse = ", "),
    .groups = "drop"
  ) %>%
  arrange(NACE, desc(N_anni_C4), Ragione_sociale)

### Grafico per HHI
p5 = ggplot(df_indici, aes(x = Anno, y = HHI, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(title = "Serie Temporale dell'Indice HHI per Settore (ricavi)",
       x = "Anno", y = "Indice HHI") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

# Visualizza il grafico HHI come interattivo
ggplotly(p5)

# Conteggio imprese utilizzate nel calcolo dell'HHI (cioè numero imprese per anno)
conteggio_imprese_HHI_ric <- function(df, settore_nome) {
  df %>%
    mutate(Ricavi_delle_vendite_migl_EUR = as.numeric(Ricavi_delle_vendite_migl_EUR)) %>%
    filter(!is.na(Ricavi_delle_vendite_migl_EUR)) %>%
    group_by(Anno) %>%
    summarise(
      N_imprese_HHI = n(),
      Tot_ricavi = sum(Ricavi_delle_vendite_migl_EUR, na.rm = TRUE),
      Settore = settore_nome,
      .groups = "drop"
    )
}

df_N_HHI_ric <- purrr::imap_dfr(
  lista_panel,
  ~ conteggio_imprese_HHI_ric(.x, settore_nome = .y)
)

df_N_HHI_ric <- df_N_HHI_ric %>%
  left_join(Settori, by = c("Settore" = "NACE")) %>%
  arrange(Settore, Anno)

# rinomino colonne
df_N_HHI_ric <- df_N_HHI_ric %>%
  rename(NACE = Settore) %>%
  rename(Settore = Settore.y)

# Se Anno è "2015" o 2015 lo trasformo in Date come negli altri grafici
df_N_HHI_plot_ric <- df_N_HHI_ric %>%
  mutate(Anno = as.Date(paste0(as.character(Anno), "-01-01")))

# Grafico numerosità imprese usate nell'HHI
p_hhi_n_ric <- ggplot(df_N_HHI_plot_ric, aes(x = Anno, y = N_imprese_HHI, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(
    title = "Serie Temporale della Numerosità di Imprese usate nel calcolo HHI (ricavi)",
    x = "Anno",
    y = "Numero imprese (HHI)"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

ggplotly(p_hhi_n_ric)

# Grafico totale ricavi nell'HHI
p_hhi_ric <- ggplot(df_N_HHI_plot_ric, aes(x = Anno, y = Tot_ricavi, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(
    title = "Serie Temporale del totale dei ricavi usati nel calcolo HHI",
    x = "Anno",
    y = "Numero dipendenti (HHI)"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

ggplotly(p_hhi_ric)


### Grafico per Gini
p6 = ggplot(df_indici, aes(x = Anno, y = Gini, color = Settore)) +
  geom_line(size = 1) +
  geom_point(size = 2) +
  labs(title = "Serie Temporale dell'Indice di Gini per Settore (ricavi)",
       x = "Anno", y = "Indice di Gini") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  guides(color = guide_legend(ncol = 2))

# Visualizza il grafico Gini come interattivo
ggplotly(p6)

### Curve di Lorenz
# Definizione della funzione
calcola_lorenz_per_anno_ricavi = function(df, nome_df) {
  anni = unique(df$Anno) # elenco degli anni unici
  for (anno in anni) {
    dati_anno = df %>% filter(Anno == anno) %>% pull(Ricavi_delle_vendite_migl_EUR) # filtra i dati per l'anno corrente
    plot( # traccia la curva di Lorenz per l'anno
      Lc(dati_anno), 
      main = paste("Curva di Lorenz -", nome_df, "Anno", anno),
      xlab = "Percentuale cumulativa delle imprese",
      ylab = "Percentuale cumulativa dei ricavi",
      col = "blue", lwd = 2
    )
    abline(0, 1, col = "red", lty = 2, lwd = 2) # aggiungi la linea di perfetta uguaglianza
  }
}

par(mfrow = c(2, 5))
lapply(names(lista_panel), function(nome) {
  calcola_lorenz_per_anno_ricavi(lista_panel[[nome]], nome)
})
par(mfrow = c(1, 1))

### 5. Analisi dell'impatto degli indici di concentrazione sulle performance delle imprese:--------------
### Funzione per calcolare la media annuale delle variabili
variabili_da_calcolare = c( # elenco delle variabili su cui calcolare la media
  "Totale_Attività_migl_EUR", "EBITDA_Vendite", "Ricavi_delle_vendite_migl_EUR", 
  "EBITDA_migl_EUR", "Utile_Netto_migl_EUR", "Redditività_delle_vendite_ROS", 
  "Redditività_del_totale_attivo_ROA", "Redditività_del_capitale_proprio_ROE", 
  "Debt_Equity_ratio", "Debt_EBITDA_ratio", "Capitale_sociale_migl_EUR", 
  "TOTALE_DEBITI_migl_EUR", "Dipendenti"
)

# Definizione della funzione per calcolare le medie annuali
calcola_media_per_anno = function(df) {
  df = df %>%
    mutate(across(all_of(variabili_da_calcolare), as.numeric))
  df %>% # raggruppa per anno e calcola la media
    group_by(Anno) %>%
    summarise(across(all_of(variabili_da_calcolare), mean, na.rm = TRUE)) %>%
    ungroup()
}

# Applica la funzione a ciascun data frame nella lista
lista_media_per_anno = lapply(lista_panel, calcola_media_per_anno)

##### Combinazione dei risultati #####

# Combina le medie annuali in un unico data frame, aggiungendo un identificatore "NACE"
lista_panel_completo = bind_rows(lista_media_per_anno, .id = "NACE")

# Unisce le informazioni settoriali
lista_panel_completo = lista_panel_completo %>%
  right_join(Settori, by = "NACE")

# Combina gli indici di concentrazione in un unico data frame
df_indici_ricavi = bind_rows(lista_indici_ricavi, .id = "Name")

# Unisce le medie annuali con gli indici di concentrazione
df_final = lista_panel_completo %>%
  left_join(df_indici_ricavi, by = c("Anno", "Name"))

# Visualizza i primi risultati per confermare la struttura
head(df_final)

# Calcolo del logaritmo di alcune variabili monetarie
df_final$log_Totale_Attività <- log(df_final$Totale_Attività_migl_EUR)
df_final$log_Capitale_sociale <- log(df_final$Capitale_sociale_migl_EUR)
df_final$log_TOTALE_DEBITI <- log(df_final$TOTALE_DEBITI_migl_EUR)

# Verifica delle trasformazioni
head(df_final[, c("Totale_Attività_migl_EUR", "log_Totale_Attività",
                  "Capitale_sociale_migl_EUR", "log_Capitale_sociale",
                  "TOTALE_DEBITI_migl_EUR", "log_TOTALE_DEBITI")])    

### Statistica Descrittiva
# Seleziona solo le colonne numeriche di interesse
df_stat <- df_final %>% select(
  CR4, HHI, Gini, 
  Redditività_delle_vendite_ROS, Redditività_del_totale_attivo_ROA, Redditività_del_capitale_proprio_ROE,
  EBITDA_Vendite, Debt_Equity_ratio, Debt_EBITDA_ratio, 
  log_Totale_Attività, log_TOTALE_DEBITI, log_Capitale_sociale
)

# Calcolo delle statistiche descrittive
statistiche_descrittive <- data.frame(
  Media = sapply(df_stat, function(x) round(mean(x, na.rm = TRUE), 3)),
  Deviazione_Standard = sapply(df_stat, function(x) round(sd(x, na.rm = TRUE), 3)),
  Minimo = sapply(df_stat, function(x) round(min(x, na.rm = TRUE), 3)),
  Massimo = sapply(df_stat, function(x) round(max(x, na.rm = TRUE), 3)),
  Mediana = sapply(df_stat, function(x) round(median(x, na.rm = TRUE), 3)),
  Q1 = sapply(df_stat, function(x) round(quantile(x, probs = 0.25, na.rm = TRUE), 3)),
  Q3 = sapply(df_stat, function(x) round(quantile(x, probs = 0.75, na.rm = TRUE), 3))
)

# Visualizza le statistiche descrittive
print(statistiche_descrittive)
kable(statistiche_descrittive, caption = "Statistiche Descrittive delle Variabili Numeriche")

# Calcola la matrice di correlazione
cor_matrix <- cor(df_stat, use = "complete.obs")

# Visualizza la matrice di correlazione
print(cor_matrix)

### Grafico della Matrice di Correlazione
new_names <- c("CR4", "HHI", "Gini", "ROS", "ROA", 
               "ROE", "EBITDA", "Debt_Equity", "Debt_EBITDA", "log_Tot_Att", "log_Tot_Debt", "log_Cap_Soc")
colnames(cor_matrix) <- new_names
rownames(cor_matrix) <- new_names

# Genera il grafico di correlazione
corrplot::corrplot(cor_matrix, method = "color", type = "upper", 
                   tl.col = "black", tl.srt = 45, # colore e orientamento delle etichette
                   tl.cex = 0.7, # dimensione etichette
                   number.cex = 0.7, # dimensione numeri
                   addCoef.col = "black", mar = c(0, 0, 0, 0)) # mostra i coefficienti di correlazione

### Preparazione del dataset panel
# Seleziona le variabili rilevanti per l'analisi
df_panel_data <- df_final %>% select(
  Anno, NACE, Settore, Dipendenti, CR4, HHI, Gini, 
  Redditività_delle_vendite_ROS, Redditività_del_totale_attivo_ROA, Redditività_del_capitale_proprio_ROE,
  EBITDA_Vendite, Debt_Equity_ratio, Debt_EBITDA_ratio, 
  log_Totale_Attività, log_TOTALE_DEBITI, log_Capitale_sociale
)

# Verifica il dataset risultante
head(df_panel_data)

### Serie temporali delle variabili di performance
# Prepara il dataset
df_performace <- df_panel_data %>%
  mutate(Anno = as.Date(paste0(Anno, "-01-01")))

# Lista delle variabili di performance
performance_vars <- c("Redditività_delle_vendite_ROS", "Redditività_del_capitale_proprio_ROE",
                      "Redditività_del_totale_attivo_ROA", "EBITDA_Vendite")

# Crea una lista per salvare i grafici
plots <- list()

# Ciclo per generare un grafico per ogni variabile di performance
for (var in performance_vars) {
  p <- ggplot(df_performace, aes(x = Anno, y = .data[[var]], color = Settore)) +
    geom_line(size = 1) +
    geom_point(size = 2) +
    labs(title = paste("Serie Temporale di", var, "per Settore"),
         x = "Anno", y = var) +
    theme_minimal() +
    theme(legend.position = "bottom") +
    guides(color = guide_legend(ncol = 2))  # Organizza la legenda in 2 colonne
  
  # Converte in grafico interattivo e salva nella lista
  plots[[var]] <- ggplotly(p)
}

# Visualizza i grafici
plots$Redditività_delle_vendite_ROS  # Esempio: Visualizza il grafico di una variabile
plots$Redditività_del_capitale_proprio_ROE
plots$Redditività_del_totale_attivo_ROA
plots$EBITDA_Vendite

### Relazione tra indici e variabili di performance aziendale
# Trasformazione in formato long
df_long <- df_panel_data %>%
  pivot_longer(cols = c("Redditività_delle_vendite_ROS", "Redditività_del_capitale_proprio_ROE", 
                        "Redditività_del_totale_attivo_ROA", "EBITDA_Vendite"),
               names_to = "Performance", values_to = "ValorePerformance") %>%
  pivot_longer(cols = c("CR4", "HHI", "Gini"), 
               names_to = "Indice", values_to = "ValoreIndice")

# Creazione del grafico con facet_grid
p <- ggplot(df_long, aes(x = ValoreIndice, y = ValorePerformance)) +
  geom_point(alpha = 0.6) +  # Punti con trasparenza per evidenziare densità
  geom_smooth(method = "lm", color = "blue", se = TRUE) +  # Aggiunge retta di regressione
  labs(title = "Relazione tra Indici e Variabili di Performance Aziendale",
       x = "Valore Indice",
       y = "Valore Performance") +
  theme_minimal() +
  facet_grid(Performance ~ Indice, scales = "free")  # Crea una griglia con righe e colonne

# Visualizza il grafico
print(p)

### 6. Analisi panel data:------------------------------------------------------
# Trasformazione delle colonne 'Anno' e 'NACE' in fattori
df_panel_data$Anno <- as.factor(df_panel_data$Anno)
df_panel_data$NACE <- as.factor(df_panel_data$NACE)

# Liste delle variabili di performance e degli indici
performance_vars <- c("Redditività_delle_vendite_ROS", "Redditività_del_capitale_proprio_ROE",
                      "Redditività_del_totale_attivo_ROA", "EBITDA_Vendite")
indici_vars <- c("CR4", "HHI", "Gini")

# Liste per raccogliere i modelli
modelli_senza_controllo <- list()
modelli_con_controllo <- list()

##### Modelli senza variabili di controllo #####

# Loop per costruire i modelli
for (perf_var in performance_vars) {
  for (indice_var in indici_vars) {
    # Formula del modello
    formula_senza <- as.formula(paste(perf_var, "~", indice_var))
    
    # Modello panel 'within' senza variabili di controllo
    model_senza <- plm(formula_senza, data = df_panel_data, index = c("NACE", "Anno"), model = "within")
    
    # Salva il modello nella lista
    modelli_senza_controllo[[paste(perf_var, indice_var, sep = "_")]] <- model_senza
  }
}

##### Modelli con variabili di controllo #####

# Loop per costruire i modelli
for (perf_var in performance_vars) {
  for (indice_var in indici_vars) {
    # Formula del modello
    formula_con <- as.formula(paste(perf_var, "~", indice_var, "+ Debt_Equity_ratio + Debt_EBITDA_ratio + log_Totale_Attività + log_TOTALE_DEBITI + log_Capitale_sociale"))
    
    # Modello panel 'within' con variabili di controllo
    model_con <- plm(formula_con, data = df_panel_data, index = c("NACE", "Anno"), model = "within")
    
    # Salva il modello nella lista
    modelli_con_controllo[[paste(perf_var, indice_var, sep = "_")]] <- model_con
  }
}

##### Visualizzazione dei risultati #####

# Visualizza i risultati dei modelli senza variabili di controllo
stargazer(modelli_senza_controllo, type = "text", title = "Risultati dei Modelli senza Variabili di Controllo")

# Visualizza i risultati dei modelli con variabili di controllo
stargazer(modelli_con_controllo, type = "text", title = "Risultati dei Modelli con Variabili di Controllo")

# modelli aggiornati

# Liste per raccogliere i modelli
modelli_ros <- list()
modelli_ebitda_vendite <- list()

for (perf_var in performance_vars) {
  for (indice_var in indici_vars) {
    # Formula del modello
    formula_con <- as.formula(paste(perf_var, "~", indice_var, "+ Debt_Equity_ratio + log_TOTALE_DEBITI + log_Capitale_sociale"))
    
    # Modello panel 'within' con variabili di controllo
    model_con <- plm(formula_con, data = df_panel_data, index = c("NACE", "Anno"), model = "within")
    
    # Salva il modello nella lista
    modelli_ros[[paste(perf_var, indice_var, sep = "_")]] <- model_con
  }
}
stargazer(modelli_ros, type = "text", title = "Risultati del modello ROS aggiornato")

for (perf_var in performance_vars) {
  for (indice_var in indici_vars) {
    # Formula del modello
    formula_con <- as.formula(paste(perf_var, "~", indice_var, "+ log_TOTALE_DEBITI"))
    
    # Modello panel 'within' con variabili di controllo
    model_con <- plm(formula_con, data = df_panel_data, index = c("NACE", "Anno"), model = "within")
    
    # Salva il modello nella lista
    modelli_ebitda_vendite[[paste(perf_var, indice_var, sep = "_")]] <- model_con
  }
}
stargazer(modelli_ebitda_vendite, type = "text", title = "Risultati del modello EBITDA_Vendite aggiornato")

### 7. Modelli panel data e test diagnostici:-----------------------------------
# Definisci le variabili di performance, gli indici e le variabili di controllo
performance_vars <- c("Redditività_delle_vendite_ROS", "Redditività_del_capitale_proprio_ROE", "Redditività_del_totale_attivo_ROA", "EBITDA_Vendite")
indices <- c("CR4", "HHI", "Gini")
control_vars <- c("Debt_Equity_ratio", "Debt_EBITDA_ratio", "log_Totale_Attività", "log_TOTALE_DEBITI", "log_Capitale_sociale")

# Funzione per eseguire i modelli e i test
run_panel_tests <- function(dep_var, indep_var, controls = NULL) {
  # Definisci le formule per i due modelli
  if (is.null(controls)) {
    formula <- as.formula(paste(dep_var, "~", indep_var))
  } else {
    formula <- as.formula(paste(dep_var, "~", indep_var, "+", paste(controls, collapse = " + ")))
  }
  
  # Modello a effetti fissi
  fixed_model <- plm(formula, data = df_panel_data, model = "within")
  
  # Modello a effetti casuali
  random_model <- plm(formula, data = df_panel_data, model = "random")
  
  # Test di Hausman
  hausman_test <- tryCatch(phtest(fixed_model, random_model), error = function(e) NA)
  
  # Modello OLS per il test di Breusch-Pagan
  ols_model <- plm(formula, data = df_panel_data, model = "pooling")
  
  # Test di Breusch-Pagan per gli effetti casuali
  bp_effects_test <- tryCatch(plmtest(ols_model, type = "bp"), error = function(e) NA)
  
  # Test di Wooldridge per autocorrelazione
  wooldridge_test <- tryCatch(pbgtest(fixed_model), error = function(e) NA)
  
  # Test di Breusch-Pagan per eteroschedasticità
  bp_hetero_test <- tryCatch(bptest(fixed_model), error = function(e) NA)
  
  # Ritorna i risultati
  list(
    Hausman_Test = hausman_test,
    BP_Effects_Test = bp_effects_test,
    Wooldridge_Test = wooldridge_test,
    BP_Hetero_Test = bp_hetero_test
  )
}

### Esecuzione dei test (sovrascrivendo il ciclo per ogni modello selezionato)
# Variabili di performance, indici e variabili di controllo
performance_vars <- c("EBITDA_Vendite")
# "Redditività_delle_vendite_ROS", "Redditività_del_capitale_proprio_ROE", "Redditività_del_totale_attivo_ROA", "EBITDA_Vendite"
indices <- c("CR4")
# "CR4", "HHI", "Gini"
control_vars <- c("log_TOTALE_DEBITI")
# "Debt_Equity_ratio", "Debt_EBITDA_ratio", "log_Totale_Attività", "log_TOTALE_DEBITI", "log_Capitale_sociale"

# Esegui i modelli e i test per ogni combinazione
results <- list()

for (dep_var in performance_vars) {
  for (indep_var in indices) {
    # Modello con solo indice
    no_controls <- run_panel_tests(dep_var, indep_var)
    # Modello con indice + variabili di controllo
    with_controls <- run_panel_tests(dep_var, indep_var, control_vars)
    
    # Salva i risultati
    results[[paste(dep_var, indep_var, "No_Controls")]] <- no_controls
    results[[paste(dep_var, indep_var, "With_Controls")]] <- with_controls
  }
}
##### Presentazione dei Risultati #####

# Crea il dataframe dei risultati
results <- data.frame(
  Modello = rep(c(
    "Redditività delle vendite ROS Gini (Con Controllo)", 
    "Redditività del capitale proprio ROE Gini (Senza Controllo)",
    "Redditività del totale attivo ROA Gini (Senza Controllo)", 
    "EBITDA Vendite CR4 (Con Controllo)"
  ), each = 4),
  Test = rep(c("Hausman Test", "BP Effects Test", "Wooldridge Test", "BP Hetero Test"), times = 4),
  Valore = c(
    1.113, 0.040, 17.136, 6.557,
    0.009, 2.437, 30.164, 0.756,
    1.093, 0.476, 25.202, 0.067,
    14.359, 0.271, 4.289, 2.096
  ),
  p_value = c(
    0.892, 0.842, 0.002, 0.161,
    0.922, 0.118, 0.000, 0.384,
    0.296, 0.490, 0.000, 0.795,
    0.001, 0.602, 0.368, 0.234
  ),
  Interpretazione = c(
    "Modello a effetti casuali preferibile", "Effetti non significativi, OLS potrebbe essere adeguato", "Presenza di autocorrelazione", "Assenza di eteroschedasticità",
    "Modello a effetti casuali preferibile", "Effetti non significativi, OLS potrebbe essere adeguato", "Presenza di autocorrelazione", "Assenza di eteroschedasticità",
    "Modello a effetti casuali preferibile", "Effetti non significativi, OLS potrebbe essere adeguato", "Presenza di autocorrelazione", "Assenza di eteroschedasticità",
    "Modello a effetti fissi preferibile", "Effetti non significativi, OLS potrebbe essere adeguato", "Assenza di autocorrelazione", "Assenza di eteroschedasticità"
  )
)

# Stampa la tabella con Kable
kable(results, format = "html", caption = "Risultati dei Test per Modelli Panel Completi") %>%
  kable_styling(full_width = F)