source("./normalizar/normaliza_audio.R")

canciones <- listar_canciones("./data/audio")   # la carpeta que contiene 1_Classic y 2_Non_classic
info      <- auditar(canciones$fichero)

table(canciones$genero, useNA = "ifany")/sum(table(canciones$genero, useNA = "ifany"))  # canciones por clase
canciones[is.na(canciones$genero), ]       # debería salir vacío

# Limpiar: cortas, copias exactas y canciones que están en dos géneros
md5       <- unname(tools::md5sum(canciones$fichero))
n_gen     <- tapply(as.character(canciones$genero), md5, function(g) length(unique(g)))
conflicto <- md5 %in% names(n_gen)[n_gen > 1]
c(cortas = sum(info$duracion < 35), copias = sum(duplicated(md5)), conflicto = sum(conflicto))

limpias <- canciones[info$duracion >= 35 & !duplicated(md5) & !conflicto, ]
limpias$duracion <- info$duracion[match(limpias$fichero, info$fichero)]

# Separar train y test por canción, y repartir los trozos
set.seed(123)
limpias$train <- ave(limpias$codigo, limpias$codigo,
                     FUN = function(g) sample(length(g)) <= round(0.8 * length(g))) == 1
limpias$n_frag <- repartir_fragmentos(limpias)

# Comprobar y guardar
table(limpias$genero, limpias$train)
tapply(limpias$n_frag[limpias$train], limpias$genero[limpias$train], sum)
saveRDS(limpias, "limpias.rds")
