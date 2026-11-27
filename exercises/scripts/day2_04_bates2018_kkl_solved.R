# =============================================================================
# SOLUCIÓN. Ejercicio: modelos mixtos parsimoniosos con Kliegl et al. (2015),
# el segundo reanálisis de Bates et al. (2018)
#
# El ejercicio del documento day2_04_bates2018_kkl.html, resuelto. Los pasos
# son los del 2.3, con un quinto paso propio de este ejemplo.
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
# data/raw_data/KKL.rda
kkl_file <- here("data", "raw_data", "KKL.rda")

# file.exists() dice si el archivo ya está en esa ruta, y el signo ! lo niega:
# lo que va entre llaves solo se ejecuta si el archivo NO existe todavía
if (!file.exists(kkl_file)) {
  download.file(
    # url: la dirección del archivo en internet (el repositorio de GitHub)
    url = "https://github.com/dmbates/RePsychLing/raw/master/data/KKL.rda",
    # destfile: dónde se guarda en el ordenador
    destfile = kkl_file,
    # mode = "wb": el archivo se escribe tal cual, en binario. En Windows hace
    # falta para que un .rda no llegue estropeado
    mode = "wb"
  )
}

# load() lee el archivo .rda y crea el objeto KKL
load(kkl_file)

# Una fila por ensayo. tar, cardinal y size son las condiciones con sus
# nombres. sze, spt, obj, grv y orn son las mismas condiciones ya codificadas
# en números, que es lo que entra en el modelo. rt es el tiempo de respuesta
# en ms y lrt, su logaritmo.
kkl <- as_tibble(KKL) |>
  select(subj, tar, cardinal, size, rt, lrt, sze, spt, obj, grv, orn)

kkl

# =============================================================================
# El modelo máximo
# =============================================================================

# Los ocho efectos varían por participante (subj), con todas sus
# correlaciones: 8 varianzas y 28 correlaciones, 36 parámetros. El tamaño del
# objetivo (sze) cambia entre participantes, así que no tiene pendiente
# variable. Como en el código del artículo, todos los modelos se ajustan con
# máxima verosimilitud (REML = FALSE).
# En la fórmula, los efectos fijos van en la primera línea, en su forma
# corta: sze * (spt + obj + grv) * orn son cinco efectos principales, siete
# interacciones dobles y tres triples. Los efectos aleatorios van debajo.
# Tarda alrededor de medio minuto: tic() pone el cronómetro en marcha y toc()
# dice cuánto ha tardado. lmer() avisa: boundary (singular) fit.
tic()
kkl_max_36 <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv + orn + spt:orn + obj:orn + grv:orn | subj),
  data = kkl, REML = FALSE
)
toc()

# Guardar el modelo ajustado, para no tener que esperar otra vez. La próxima
# vez, en lugar de ajustarlo, se lee con la línea de readRDS() (quitando el #)
saveRDS(object = kkl_max_36, file = here("output", "kkl_max_36.rds"))
# kkl_max_36 <- readRDS(file = here("output", "kkl_max_36.rds"))

# El modelo, con sus efectos aleatorios y sus efectos fijos.
# ranef.comp = "Std.Dev." deja en la parte aleatoria solo las desviaciones
# típicas, sin las varianzas
print(summary(kkl_max_36), ranef.comp = "Std.Dev.")

# rePCA(): cuántas dimensiones de efectos aleatorios sostienen los datos.
# summary() da la proporción acumulada de varianza (Cumulative Proportion):
# las dimensiones que sostienen los datos son los componentes que hacen falta
# para llegar a 1. Aquí, cinco de ocho.
summary(rePCA(kkl_max_36))

# El modelo está sobreparametrizado (overparameterized): le estamos pidiendo
# demasiado a los datos

# =============================================================================
# Paso 1. Quitar correlaciones y PCA
# =============================================================================

# Las mismas ocho varianzas, sin ninguna correlación: la doble barra ||
kkl_zcp_8 <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv + orn + spt:orn + obj:orn + grv:orn || subj),
  data = kkl, REML = FALSE
)

# Dos desviaciones típicas salen en 0 o casi: obj:orn y grv:orn
VarCorr(kkl_zcp_8)

# Siete componentes de ocho tienen varianza, y el séptimo menos del 1 %
summary(rePCA(kkl_zcp_8))

# =============================================================================
# Paso 2. Quitar varianzas que valen cero y PCA
# =============================================================================

# Los efectos que se quitan en este paso van comentados con #, cada uno en
# su línea. Quedan seis
kkl_zcp_6 <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv + orn + spt:orn
     # + obj:orn
     # + grv:orn
     || subj),
  data = kkl, REML = FALSE
)

# lmer() ya no avisa
VarCorr(kkl_zcp_6)

# Los seis componentes tienen varianza: el modelo está identificado
summary(rePCA(kkl_zcp_6))

# =============================================================================
# Paso 3. Quitar varianzas no significativas con anova() y PCA
# =============================================================================

# Las seis varianzas de kkl_zcp_6 se prueban de una en una: la interacción,
# las pendientes de menor a mayor (obj, grv, spt, orn) y el intercepto.
# Si el test no es significativo (p > .05), la varianza se quita.

# 1 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de spt:orn
VarCorr(kkl_zcp_6)

kkl_no_so <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv + orn
     # + spt:orn
     || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_so, kkl_zcp_6)

# 2 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de obj
VarCorr(kkl_zcp_6)

kkl_no_obj <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt
     # + obj
     + grv + orn + spt:orn || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_obj, kkl_zcp_6)

# 3 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de grv
VarCorr(kkl_zcp_6)

kkl_no_grv <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj
     # + grv
     + orn + spt:orn || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_grv, kkl_zcp_6)

# 4 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de spt
VarCorr(kkl_zcp_6)

kkl_no_spt <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1
     # + spt
     + obj + grv + orn + spt:orn || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_spt, kkl_zcp_6)

# 5 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de orn
VarCorr(kkl_zcp_6)

kkl_no_orn <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv
     # + orn
     + spt:orn || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_orn, kkl_zcp_6)

# 6 de 6. Las desviaciones típicas del modelo actual, y el modelo sin la
# varianza de el intercepto
VarCorr(kkl_zcp_6)

# 0 en lugar de 1: sin el intercepto por participante
kkl_no_int <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (0 + spt + obj + grv + orn + spt:orn || subj),
  data = kkl, REML = FALSE
)

anova(kkl_no_int, kkl_zcp_6)

# Quitar cualquiera de las seis empeora el ajuste: las seis se quedan

# =============================================================================
# Paso 4. Volver a incluir las correlaciones
# =============================================================================

# Las seis varianzas con las correlaciones entre ellas: 15 parámetros más
kkl_cor_6 <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + obj + grv + orn + spt:orn | subj),
  data = kkl, REML = FALSE
)

# Con las correlaciones el ajuste mejora: chi2(15) = 50.04
anova(kkl_zcp_6, kkl_cor_6)

# Los seis componentes tienen varianza: con las correlaciones el modelo no es
# degenerado
summary(rePCA(kkl_cor_6))

# Las correlaciones mayores son las tres entre el intercepto, spt y grv. Las
# otras doce (las de obj, orn y spt:orn) son débiles
print(VarCorr(kkl_cor_6), comp = "Std.Dev.", digits = 3)

# =============================================================================
# Paso 5. Quitar las correlaciones débiles
# =============================================================================

# Se dejan solo las tres correlaciones entre el intercepto, spt y grv. Las
# otras tres varianzas van en términos aparte, sin correlación.
kkl_final <- lmer(
  lrt ~ 1 + sze * (spt + obj + grv) * orn +
    (1 + spt + grv | subj) +
    (0 + obj | subj) +
    (0 + orn | subj) +
    (0 + spt:orn | subj),
  data = kkl, REML = FALSE
)

# Quitar 12 correlaciones no empeora el ajuste: chi2(12) = 8.39
anova(kkl_final, kkl_cor_6)

# =============================================================================
# El modelo final
# =============================================================================

# Seis varianzas y tres correlaciones: 9 parámetros en lugar de 36
summary(kkl_final)

# El modelo final no ajusta peor que el máximo, con 27 parámetros menos
anova(kkl_final, kkl_max_36)

sessionInfo()
