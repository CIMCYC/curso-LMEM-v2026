# =============================================================================
# Ejercicio: modelos mixtos parsimoniosos con Kliegl et al. (2015),
# el segundo reanálisis de Bates et al. (2018)
#
# El ejercicio del documento day2_04_bates2018_kkl.html. Los datos y el
# modelo máximo están hechos. Los cinco pasos se completan donde pone
# TU_CODIGO_AQUI, con los mismos nombres de objetos que pide el documento.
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
# EJERCICIO: reducir la parte aleatoria con los pasos del 2.3
# =============================================================================
# En todas las comparaciones el criterio es el mismo: el test no es
# significativo si p > .05.

# =============================================================================
# Paso 1. Quitar correlaciones y PCA
# =============================================================================

# 1. Ajustar kkl_zcp_8: el modelo máximo sin correlaciones, con || en lugar
#    de |

# TU_CODIGO_AQUI

# 2. Mirar sus desviaciones típicas con VarCorr(). ¿Cuántas valen cero o casi
#    cero?

# TU_CODIGO_AQUI

# 3. Mirar sus dimensiones con summary(rePCA()). ¿Con cuántos componentes
#    llega a 1 la proporción acumulada?

# TU_CODIGO_AQUI

# =============================================================================
# Paso 2. Quitar varianzas que valen cero y PCA
# =============================================================================

# 1. Ajustar kkl_zcp_6: el mismo modelo sin las varianzas que valen cero o
#    casi cero. Comentarlas con #, cada una en su línea. ¿Sigue avisando
#    lmer() de un ajuste degenerado?

# TU_CODIGO_AQUI

# 2. Mirar sus desviaciones típicas con VarCorr() y sus dimensiones con
#    summary(rePCA()). ¿Tienen varianza todos los componentes?

# TU_CODIGO_AQUI

# =============================================================================
# Paso 3. Quitar varianzas no significativas con anova() y PCA
# =============================================================================

# Probar las seis varianzas de kkl_zcp_6, de una en una y en el orden del
# 2.3: la interacción, las pendientes de menor a mayor y, al final, el
# intercepto. Para cada una: ajustar el modelo sin ella y compararlo con
# kkl_zcp_6 con anova(). Si p > .05, la varianza se quita.
# Para quitar el intercepto se escribe 0 en lugar de 1.
# ¿Se puede quitar alguna?

# 1 de 6

# TU_CODIGO_AQUI

# 2 de 6

# TU_CODIGO_AQUI

# 3 de 6

# TU_CODIGO_AQUI

# 4 de 6

# TU_CODIGO_AQUI

# 5 de 6

# TU_CODIGO_AQUI

# 6 de 6

# TU_CODIGO_AQUI

# =============================================================================
# Paso 4. Volver a incluir las correlaciones
# =============================================================================

# 1. Ajustar kkl_cor_6: las seis varianzas con las correlaciones entre ellas
#    (una barra, |)

# TU_CODIGO_AQUI

# 2. Compararlo con kkl_zcp_6 con anova(). ¿Mejoran el ajuste las
#    correlaciones?

# TU_CODIGO_AQUI

# 3. Mirar sus dimensiones con summary(rePCA()) y las correlaciones con
#    VarCorr(). ¿Cuáles son las más grandes?

# TU_CODIGO_AQUI

# =============================================================================
# Paso 5. Quitar las correlaciones débiles
# =============================================================================

# Este paso es propio de este ejemplo.
# 1. Ajustar kkl_final: solo con las correlaciones entre el intercepto, spt
#    y grv. Las otras tres varianzas van en términos aparte, sin
#    correlación: (0 + obj | subj), etc.

# TU_CODIGO_AQUI

# 2. Compararlo con kkl_cor_6 con anova(). ¿Empeora el ajuste al quitar las
#    correlaciones débiles?

# TU_CODIGO_AQUI

# =============================================================================
# El modelo final
# =============================================================================

# 1. Mirar el modelo final con summary()

# TU_CODIGO_AQUI

# 2. Compararlo con el modelo máximo, kkl_max_36, con anova(). ¿Cuántos
#    parámetros menos tiene? ¿Ajusta peor que el máximo?

# TU_CODIGO_AQUI

sessionInfo()
