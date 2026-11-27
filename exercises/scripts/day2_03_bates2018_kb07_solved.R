# =============================================================================
# SOLUCIÓN. Modelos mixtos parsimoniosos: Kronmüller y Barr (2007),
# el reanálisis de Kronmüller y Barr (2007)
#
# El código del documento day2_03_bates2018_kb07.html, en el mismo orden y
# con los mismos nombres de objetos. Para ejecutarlo línea a línea en RStudio
# (Ctrl/Cmd + Enter) mientras se sigue el documento.
# Abrir antes el proyecto exercises.Rproj: here() busca los datos desde ahí.
# =============================================================================

# install.packages(c("tidyverse", "lme4", "here", "tictoc"))
library(tidyverse)
library(lme4)
library(here)
library(tictoc)  # tic() y toc(): cuánto tarda un bloque de código

options(scipen = 999, width = 120)  # sin notación científica, consola ancha

# =============================================================================
# Los datos
# =============================================================================

# Descargar los datos del repositorio de RePsychLing (solo la primera vez).
# La ruta donde se guarda el archivo, dentro del proyecto:
# data/raw_data/kb07.rda
kb07_file <- here("data", "raw_data", "kb07.rda")

# file.exists() dice si el archivo ya está en esa ruta, y el signo ! lo niega:
# lo que va entre llaves solo se ejecuta si el archivo NO existe todavía
if (!file.exists(kb07_file)) {
  download.file(
    # url: la dirección del archivo en internet (el repositorio de GitHub)
    url = "https://github.com/dmbates/RePsychLing/raw/master/data/kb07.rda",
    # destfile: dónde se guarda en el ordenador
    destfile = kb07_file,
    # mode = "wb": el archivo se escribe tal cual, en binario. En Windows hace
    # falta para que un .rda no llegue estropeado
    mode = "wb"
  )
}

# load() lee el archivo .rda y crea el objeto kb07
load(kb07_file)
kb07 <- as_tibble(kb07)
print(kb07)

# Cuántos ensayos hay en cada una de las ocho condiciones
xtabs(~ S + P + C, data = kb07)

# =============================================================================
# El modelo máximo
# =============================================================================

# Los ocho efectos varían por participante (subj) y por ítem, con todas sus
# correlaciones: 72 parámetros en la parte aleatoria. Las interacciones se
# escriben con dos puntos (S:P). Como en el artículo, todos los modelos se
# ajustan con máxima verosimilitud (REML = FALSE).
# Tarda alrededor de un minuto: tic() pone el cronómetro en marcha y toc()
# dice cuánto ha tardado
tic()
kb_max_72 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                    (1 + S + P + C + S:P + S:C + P:C + S:P:C | subj) +
                    (1 + S + P + C + S:P + S:C + P:C + S:P:C | item),
                  data = kb07, REML = FALSE)
toc()

# Guardar el modelo ajustado, para no tener que esperar otra vez. La próxima
# vez, en lugar de ajustarlo, se lee con la línea de readRDS() (quitando el #)
saveRDS(object = kb_max_72, file = here("output", "kb_max_72.rds"))
# kb_max_72 <- readRDS(file = here("output", "kb_max_72.rds"))

# El modelo, con sus efectos aleatorios y sus efectos fijos.
# ranef.comp = "Std.Dev." deja en la parte aleatoria solo las desviaciones
# típicas, sin las varianzas. Los tres efectos principales son claros y
# ninguna interacción lo es. Con -1 y +1, cada coeficiente es la mitad de la
# diferencia entre los dos niveles.
print(summary(kb_max_72), ranef.comp = "Std.Dev.")

# --- Cuántas dimensiones sostienen los datos ---------------------------------

# rePCA(): componentes principales de la matriz de varianzas y correlaciones
# estimada, un bloque por factor aleatorio. summary() da la proporción
# acumulada de varianza (Cumulative Proportion): las dimensiones que sostienen
# los datos son los componentes que hacen falta para llegar a 1.00. Cuatro en
# los participantes y cinco en los ítems.
summary(rePCA(kb_max_72))

# El modelo está sobreparametrizado (overparameterized): le estamos pidiendo
# demasiado a los datos

# =============================================================================
# Paso 1. Quitar correlaciones y PCA
# =============================================================================

# Las mismas 16 varianzas, sin ninguna correlación: la doble barra ||
kb_zcp_16 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                    (1 + S + P + C + S:P + S:C + P:C + S:P:C || subj) +
                    (1 + S + P + C + S:P + S:C + P:C + S:P:C || item),
                  data = kb07, REML = FALSE)

# Cuatro desviaciones típicas salen en 0 o casi: S:C y S:P:C por
# participante, S y S:P por ítem
VarCorr(kb_zcp_16)

# La proporción acumulada llega a 1.00 con 6 + 6 componentes: 12 de 16
summary(rePCA(kb_zcp_16))

# =============================================================================
# Paso 2. Quitar varianzas que valen cero y PCA
# =============================================================================

# Sin las cuatro varianzas estimadas en cero: quedan 12
# Los efectos que se quitan en este paso van comentados con #, cada uno en
# su línea
kb_zcp_12 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                    (1 + S + P + C + S:P
                     # + S:C
                     + P:C
                     # + S:P:C
                     || subj) +
                    (1
                     # + S
                     + P + C
                     # + S:P
                     + S:C + P:C + S:P:C || item),
                  data = kb07, REML = FALSE)

VarCorr(kb_zcp_12)

# Los seis componentes de cada factor tienen varianza: 12 de 12. El modelo ya
# no es degenerado, está identificado
summary(rePCA(kb_zcp_12))

# =============================================================================
# Paso 3. Quitar varianzas no significativas con anova() y PCA
# =============================================================================

# Las varianzas se quitan de una en una. Primero, las interacciones de orden
# más alto. Dentro del mismo orden, la más pequeña. Cada modelo se compara
# con el anterior: si el test no es significativo (p > .05), la varianza se
# quita.

# 1 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# S:P:C por ítem: quedan 11
VarCorr(kb_zcp_12)

kb_zcp_11 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                    (1 + S + P + C + S:P + P:C || subj) +
                    (1 + P + C + S:C + P:C
                     # + S:P:C
                     || item),
                  data = kb07, REML = FALSE)

anova(kb_zcp_11, kb_zcp_12)

# 2 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# S:C por ítem: quedan 10
VarCorr(kb_zcp_11)

kb_zcp_10 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                    (1 + S + P + C + S:P + P:C || subj) +
                    (1 + P + C
                     # + S:C
                     + P:C || item),
                  data = kb07, REML = FALSE)

anova(kb_zcp_10, kb_zcp_11)

# 3 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# P:C por ítem: quedan 9
VarCorr(kb_zcp_10)

kb_zcp_9 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1 + S + P + C + S:P + P:C || subj) +
                   (1 + P + C
                    # + P:C
                    || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_9, kb_zcp_10)

# 4 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# P:C por participante: quedan 8
VarCorr(kb_zcp_9)

kb_zcp_8 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1 + S + P + C + S:P
                    # + P:C
                    || subj) +
                   (1 + P + C || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_8, kb_zcp_9)

# 5 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# S:P por participante: quedan 7
VarCorr(kb_zcp_8)

kb_zcp_7 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1 + S + P + C
                    # + S:P
                    || subj) +
                   (1 + P + C || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_7, kb_zcp_8)

# 6 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# S por participante: quedan 6
VarCorr(kb_zcp_7)

kb_zcp_6 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1
                    # + S
                    + P + C || subj) +
                   (1 + P + C || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_6, kb_zcp_7)

# 7 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# P por participante: quedan 5
VarCorr(kb_zcp_6)

kb_zcp_5 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1
                    # + P
                    + C || subj) +
                   (1 + P + C || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_5, kb_zcp_6)

# 8 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# C por ítem: quedan 4
VarCorr(kb_zcp_5)

kb_zcp_4 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1 + C || subj) +
                   (1 + P
                    # + C
                    || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_4, kb_zcp_5)

# 9 de 9. Las desviaciones típicas del modelo actual, y el modelo sin
# C por participante: quedan 3
VarCorr(kb_zcp_4)

kb_zcp_3 <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1
                    # + C
                    | subj) +
                   (1 + P || item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_3, kb_zcp_4)

# Quedan tres varianzas: los dos interceptos y el precedente por ítem
VarCorr(kb_zcp_3)

# Paso intermedio: frente al modelo identificado de 12 varianzas
anova(kb_zcp_3, kb_zcp_12)

# ¿Se puede quitar alguna más? Cada una de las tres por separado, frente al
# modelo de tres varianzas. Sin la varianza del precedente por ítem:
kb_no_p <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                  (1 | subj) +
                  (1
                   # + P
                   | item),
                data = kb07, REML = FALSE)

anova(kb_no_p, kb_zcp_3)

# Sin el intercepto por participante:
kb_no_s <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                  # (1 | subj) +
                  (1 + P || item),
                data = kb07, REML = FALSE)

anova(kb_no_s, kb_zcp_3)

# Sin el intercepto por ítem:
kb_no_i <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                  (1 | subj) +
                  (0 + P | item),
                data = kb07, REML = FALSE)

anova(kb_no_i, kb_zcp_3)

# Las dimensiones del modelo de tres varianzas: un componente por
# participante y dos por ítem, todos con varianza
summary(rePCA(kb_zcp_3))

# =============================================================================
# Paso 4. Volver a incluir las correlaciones
# =============================================================================

# Se añade la correlación entre el intercepto y el precedente por ítem:
# de (1 | item) + (0 + P | item) a (1 + P | item)
kb_final <- lmer(RTtrunc ~ 1 + S + P + C + S:P + S:C + P:C + S:P:C +
                   (1 | subj) +
                   (1 + P | item),
                 data = kb07, REML = FALSE)

anova(kb_zcp_3, kb_final)

# =============================================================================
# El modelo final
# =============================================================================

summary(kb_final)

# --- El modelo final frente al máximo ----------------------------------------

# El modelo final no ajusta peor que el máximo, con 68 parámetros menos
anova(kb_final, kb_max_72)

sessionInfo()
