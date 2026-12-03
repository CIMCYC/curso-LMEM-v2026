# =============================================================================
# Tarea de decisión léxica: los aciertos y los errores (de JATOS a datos
# limpios)
#
# El mismo archivo de JATOS del Día 1, leído de la misma manera. La diferencia
# está en lo que se guarda: aquí se quedan TODOS los ensayos con palabras,
# los aciertos y los errores, porque lo que se analiza es si la respuesta fue
# correcta (1) o no (0).
# Abrir antes el proyecto exercises.Rproj: here() busca los datos desde ahí.
#
# Entrada: el archivo de resultados que exporta JATOS, en data/raw_data/
# (jatos_results_*.txt; si hay varios, se usa el más reciente).
# Salida: data/processed_data/ldt_accuracy.csv
# =============================================================================

# install.packages(c("tidyverse", "jsonlite", "here"))
library(tidyverse)
library(jsonlite)  # lee el formato JSON en el que JATOS guarda los datos
library(here)      # rutas desde la raíz del proyecto (exercises.Rproj)

options(scipen = 999)  # sin notación científica

# Si no está abierto el proyecto exercises.Rproj, here() apunta a otra
# carpeta y no encuentra los datos: mejor parar aquí con un mensaje claro
if (!file.exists(here("exercises.Rproj"))) {
  stop("Abre el proyecto exercises.Rproj (carpeta exercises) y vuelve a ejecutar el script.")
}

# =============================================================================
# 1. Leer el archivo de JATOS (igual que en el Día 1)
# =============================================================================

# El export de JATOS más reciente de data/raw_data/
candidates <- list.files(
  path = here("data", "raw_data"),
  pattern = "^jatos_results_.*\\.txt$",
  full.names = TRUE
)
if (length(candidates) == 0) {
  stop("No hay ningun archivo jatos_results_*.txt en data/raw_data/")
}
jatos_file <- candidates[which.max(file.mtime(candidates))]
print(paste("Archivo de JATOS:", basename(jatos_file)))

# Cada sesión completa es una línea que empieza por {"data"
raw_lines <- read_lines(jatos_file)
json_lines <- raw_lines[str_starts(raw_lines, fixed("{\"data\""))]

sessions <- map(json_lines, \(line) fromJSON(line, simplifyVector = TRUE))
sessions <- keep(sessions, \(s) is.data.frame(s$data) && nrow(s$data) > 0)

# Una tabla con todos los ensayos de todos los participantes
trials_raw <- map(sessions, \(s) {
  s$data |>
    select(ESTIM, condition, WF, SF, response, correct, response_time) |>
    mutate(sesion_jatos = s$context$jatosStudyResultId)
}) |>
  list_rbind() |>
  as_tibble()

# =============================================================================
# 2. Variables con nombres claros (igual que en el Día 1)
# =============================================================================

# condition: "np" = pseudopalabra; aa, ab, ba, bb = palabra.
# WF = frecuencia de la palabra, SF = frecuencia silábica; a = alta, b = baja.
d <- trials_raw |>
  mutate(
    participante = paste0("P", str_pad(as.integer(factor(sesion_jatos)), 2,
                                       pad = "0")),
    estimulo = ESTIM,
    tipo = if_else(condition == "np", "pseudopalabra", "palabra"),
    frecuencia_palabra = case_when(WF == "a" ~ "alta", WF == "b" ~ "baja"),
    frecuencia_silabica = case_when(SF == "a" ~ "alta", SF == "b" ~ "baja"),
    correcto = as.integer(correct),
    RT = as.numeric(response_time)
  ) |>
  select(participante, estimulo, tipo, frecuencia_palabra,
         frecuencia_silabica, correcto, RT)

# =============================================================================
# 3. Participantes: los mismos que en el análisis del tiempo de respuesta
# =============================================================================

# Quien acierta al menos el 80 % de todos sus ensayos (palabras y
# pseudopalabras). Es el mismo criterio del Día 1.
accuracy_by_participant <- d |>
  summarise(accuracy = mean(correcto), .by = participante)

good_participants <- accuracy_by_participant |>
  filter(accuracy >= 0.80)

# =============================================================================
# 4. Ensayos: todas las palabras, con aciertos y errores
# =============================================================================

# Solo las palabras: las pseudopalabras no tienen frecuencia.
# correcto vale 1 si la respuesta fue correcta y 0 si no.
ldt_accuracy <- d |>
  filter(participante %in% good_participants$participante,
         tipo == "palabra") |>
  select(participante, estimulo, frecuencia_palabra, frecuencia_silabica,
         correcto, RT)

# Cuántos participantes, cuántas palabras y cuántos errores
print(paste("Participantes:", n_distinct(ldt_accuracy$participante)))
print(paste("Palabras:", n_distinct(ldt_accuracy$estimulo)))
print(paste("Ensayos:", nrow(ldt_accuracy)))
print(paste("Errores:", sum(ldt_accuracy$correcto == 0)))

# =============================================================================
# 5. Guardar
# =============================================================================

# La carpeta se crea si no existe
dir.create(here("data", "processed_data"), showWarnings = FALSE)

# write_excel_csv: UTF-8 con BOM, para que Excel muestre bien las tildes
write_excel_csv(
  x = ldt_accuracy,
  file = here("data", "processed_data", "ldt_accuracy.csv")
)
