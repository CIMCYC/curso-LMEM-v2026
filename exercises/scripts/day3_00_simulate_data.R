# =============================================================================
# Día 3: los datos simulados de los ejercicios
#
# Este script se ejecuta entero, sin tocar nada. Los documentos de ejercicios
# lo llaman con source(). Crea tres conjuntos de datos:
#   data_terapia: una terapia evaluada en cuatro momentos
#   data_ensayo:  un ensayo con dos grupos, evaluados antes y después
#   data_usos:    la tarea de usos alternativos, con personas en tríadas
# =============================================================================

library(tidyverse)

# =============================================================================
# 1. data_terapia: sesenta pacientes, cuatro evaluaciones con el BDI-II
# =============================================================================

set.seed(42)

# Cada paciente tiene su propio nivel de gravedad: se aparta de la media con
# una desviación típica de 6 puntos
pacientes <- tibble(paciente            = sprintf("pac%02d", 1:60),
                    desviacion_paciente = rnorm(n = 60, mean = 0, sd = 6))

niveles_momento <- c("pre", "post", "3 meses", "6 meses")

# Cada paciente se evalúa en los cuatro momentos. La media en cada uno es 30,
# 18, 20 y 21, y cada medida lleva un ruido con desviación típica de 4 puntos
data_terapia <- expand_grid(paciente = pacientes$paciente,
                            momento  = niveles_momento) |>
  left_join(pacientes, by = "paciente") |>
  mutate(media_momento = case_when(momento == "pre"     ~ 30,
                                   momento == "post"    ~ 18,
                                   momento == "3 meses" ~ 20,
                                   momento == "6 meses" ~ 21),
         bdi     = round(media_momento + desviacion_paciente +
                           rnorm(n = n(), mean = 0, sd = 4))) |>
  select(paciente, momento, bdi)

# Como en un estudio real, no todos los pacientes llegan al final. Algunos
# dejan de venir después de una evaluación y ya no vuelven. evaluaciones dice
# cuántas hace cada paciente: dos como mínimo, el pre y el post
abandonos <- tibble(paciente     = pacientes$paciente,
                    evaluaciones = sample(x = 2:4, size = 60, replace = TRUE,
                                          prob = c(0.10, 0.15, 0.75)))

data_terapia <- data_terapia |>
  left_join(abandonos, by = "paciente") |>
  filter(match(momento, niveles_momento) <= evaluaciones) |>
  select(paciente, momento, bdi)

# =============================================================================
# 2. data_ensayo: ochenta pacientes en dos grupos, evaluados dos veces
# =============================================================================

set.seed(43)

# Las medias: lista de espera 30 y 28, TCC 30 y 18. Cada paciente se aparta
# de la media de su grupo con una desviación típica de 6 puntos
data_ensayo <- tibble(paciente            = sprintf("p%02d", 1:80),
                      grupo               = rep(c("lista de espera", "TCC"),
                                                each = 40),
                      desviacion_paciente = rnorm(n = 80, mean = 0, sd = 6)) |>
  expand_grid(momento = c("pre", "post")) |>
  mutate(media_celda = case_when(
           grupo == "lista de espera" & momento == "pre"  ~ 30,
           grupo == "lista de espera" & momento == "post" ~ 28,
           grupo == "TCC"             & momento == "pre"  ~ 30,
           grupo == "TCC"             & momento == "post" ~ 18
         ),
         bdi     = round(media_celda + desviacion_paciente +
                           rnorm(n = n(), mean = 0, sd = 4)),
         grupo   = factor(grupo, levels = c("lista de espera", "TCC")),
         momento = factor(momento, levels = c("pre", "post"))) |>
  select(paciente, grupo, momento, bdi)

# =============================================================================
# 3. data_usos: la tarea de usos alternativos, 96 personas en 32 tríadas
# =============================================================================

set.seed(42)

# 32 tríadas: la mitad trabaja sola y la otra mitad en grupo. Hay tríadas
# con más ideas que otras: cada una se aparta de la media, en la escala del
# logaritmo
triadas <- tibble(triada = paste0("t", 1:32),
                  contexto = rep(c("solo", "en grupo"), times = 16),
                  desviacion_triada = rnorm(n = 32, mean = 0, sd = 0.20))

# Tres personas por tríada. Cada persona está en una sola tríada: está
# anidada en ella
participantes <- tibble(triada = rep(triadas$triada, each = 3),
                        participante = paste0("p", 1:96),
                        desviacion_participante = rnorm(n = 96, mean = 0,
                                                        sd = 0.25))

# Seis objetos, y unos dan más juego que otros
objetos <- tibble(objeto = c("ladrillo", "clip", "zapato",
                             "botella", "cuchara", "manta"),
                  desviacion_objeto = rnorm(n = 6, mean = 0, sd = 0.15))

# Todas las personas hacen todos los objetos. La media es de 8 usos trabajando
# solo y de 6 en grupo. rpois() saca un conteo con esa media
data_usos <- expand_grid(participante = participantes$participante,
                         objeto = objetos$objeto) |>
  left_join(participantes, by = "participante") |>
  left_join(triadas, by = "triada") |>
  left_join(objetos, by = "objeto") |>
  mutate(media_contexto = if_else(contexto == "solo", 8, 6),
         usos = rpois(n = n(),
                      lambda = media_contexto *
                        exp(desviacion_triada + desviacion_participante +
                              desviacion_objeto))) |>
  select(triada, participante, objeto, contexto, usos)

# Lo que solo servía para simular se quita: quedan data_terapia, data_ensayo
# y data_usos
rm(pacientes, niveles_momento, abandonos, triadas, participantes, objetos)
