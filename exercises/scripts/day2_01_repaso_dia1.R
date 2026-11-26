# =============================================================================
# Repaso del Día 1: el modelo lineal mixto con sleepstudy
#
# El código del documento day2_01_repaso_dia1.html, en el mismo orden y con
# los mismos nombres de objetos. Para ejecutarlo línea a línea en RStudio
# (Ctrl/Cmd + Enter) mientras se sigue el documento.
# =============================================================================

# install.packages(c("tidyverse", "lme4", "lmerTest", "afex", "performance",
#                    "see"))
library(tidyverse)
library(lme4)

options(scipen = 999, width = 120)  # sin notación científica, consola ancha

# =============================================================================
# Los datos
# =============================================================================

# sleepstudy (Belenky et al., 2003) viene con lme4: 18 participantes, diez
# días cada uno (Days, de 0 a 9) y el tiempo medio de reacción de cada día
# (Reaction, en ms)
data("sleepstudy", package = "lme4")
sleep <- as_tibble(sleepstudy)
print(sleep)

# =============================================================================
# Interceptos y pendientes variables
# =============================================================================

# Efectos fijos: 1 + Days, el intercepto y la pendiente de los días del
# participante medio.
# Efectos aleatorios: (1 + Days | Subject), el intercepto y la pendiente
# son distintos para cada participante.
# REML = TRUE es el valor por defecto de lmer(). Se usa para interpretar un
# modelo: estima mejor las varianzas de los efectos aleatorios.
sleep_model_slopes <- lmer(Reaction ~ 1 + Days +
                             (1 + Days | Subject),
                           data = sleep)

summary(sleep_model_slopes)

# =============================================================================
# El p-valor de un efecto fijo
# =============================================================================

# La regla: los dos modelos llevan la misma estructura aleatoria,
# (1 + Days | Subject). Solo se diferencian en el efecto fijo de los días.
# Los dos con REML = FALSE (máxima verosimilitud).
null_ml <- lmer(Reaction ~ 1 +
                  (1 + Days | Subject),
                data = sleep, REML = FALSE)

slopes_ml <- lmer(Reaction ~ 1 + Days +
                    (1 + Days | Subject),
                  data = sleep, REML = FALSE)

# Likelihood Ratio Test (LRT)
anova(null_ml, slopes_ml)

# --- Con afex::mixed() --------------------------------------------------------

# mixed() hace por dentro la comparación de modelos: ajusta el modelo completo
# y un modelo sin cada efecto fijo, con la misma estructura aleatoria. Con
# method = "LRT" es el mismo test de razón de verosimilitudes de arriba.
sleep_afex <- afex::mixed(Reaction ~ 1 + Days +
                            (1 + Days | Subject),
                          data = sleep, method = "LRT")

sleep_afex$anova_table

# --- Con lmerTest -------------------------------------------------------------

# lmerTest da un p-valor para cada efecto fijo en el propio summary(), con
# los grados de libertad de Satterthwaite. El modelo se ajusta con su versión
# de lmer(): no hace falta ajustar dos modelos.
sleep_lmertest <- lmerTest::lmer(Reaction ~ 1 + Days +
                                   (1 + Days | Subject),
                                 data = sleep)

summary(sleep_lmertest)

# =============================================================================
# Los supuestos del modelo
# =============================================================================

# Antes de redactar los resultados se comprueban los supuestos. Son los
# mismos del modelo lineal. check_model() los enseña todos de una vez y, para
# un modelo mixto, añade la normalidad de los efectos aleatorios.
performance::check_model(sleep_model_slopes)

# =============================================================================
# Extra: generar datos nuevos con el modelo generativo
# =============================================================================

# La ecuación del modelo es una receta para fabricar datos. Se sigue paso a
# paso, con los números de la salida.

set.seed(42)  # para que salgan siempre los mismos números

# Los parámetros, con los números de la salida
alpha     <- 251.4  # intercepto
beta      <- 10.5   # pendiente de los días
tau_alpha <- 24.7   # desviación típica de los interceptos
tau_beta  <- 5.9    # desviación típica de las pendientes
sigma     <- 25.6   # desviación típica del residuo

# 1. Los participantes: cada uno con su desviación del intercepto (u) y de
#    la pendiente (v), sacadas de una normal centrada en cero.
#    La correlación entre u y v es casi cero (0.07): para simplificar, aquí
#    se generan por separado.
n_subjects <- 18
subjects <- tibble(Subject = 1:n_subjects,
                   u = rnorm(n = n_subjects, mean = 0, sd = tau_alpha),
                   v = rnorm(n = n_subjects, mean = 0, sd = tau_beta))

# 2. Los datos: diez días por participante (expand_grid() hace todas las
#    combinaciones de participante y día). Cada medida es la ecuación del
#    modelo, con un residuo distinto en cada una
sleep_new <- expand_grid(Subject = 1:n_subjects, Days = 0:9) |>
  left_join(subjects, by = join_by(Subject)) |>
  mutate(epsilon = rnorm(n = n(), mean = 0, sd = sigma),
         Reaction = alpha + u + (beta + v) * Days + epsilon)

print(sleep_new)

sessionInfo()
