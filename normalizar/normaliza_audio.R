# Normalización de los audios para el clasificador de géneros
# install.packages(c("av", "tuneR"))
library(av)      # lee mp3/wav y remuestrea CON filtro antialiasing (ffmpeg)
library(tuneR)   # readWave. Ojo: tuneR::downsample NO filtra y produce aliasing

# Auditoría (23-12-2026): 2019 audios, 0 dañados. Los 1713 originales están a
# 44100 Hz; Urban, 305 de 306 a 48000 Hz. De 96 a 320 kbps. A 22050 Hz todos
# quedan con la misma frecuencia y por debajo del corte de los mp3 de 96-128 kbps.
FS_OBJ    <- 22050   # Hz. Banda útil: hasta fs/2 = 11025 Hz
RMS_OBJ   <- 0.03    # RMS común a todas las canciones (-30 dBFS: deja margen a los picos)
UMBRAL_DB <- -60     # silencio: ventanas 60 dB por debajo de la más fuerte
DUR_SEG   <- 5       # s por fragmento
N_SEG     <- 6       # fragmentos por canción en test (6 x 5 = 30 s)
POR_CLASE <- 1280    # fragmentos por género en train (igual en todos)
P_TRAIN   <- 0.7     # 70 % train, 30 % test, por canciones


# LISTADO: recorre todo el árbol y saca el género de la ruta --------------------
# El género es la carpeta que cuelga directamente de 1_classic o 2_non-classic.
# Lo que haya más adentro se recorre, pero no cambia la etiqueta.
GENEROS <- c(Symphony = 3, Opera = 4, Solo = 5, Chamber = 6, Pop = 7,
             Dance_and_house = 8, Indie = 9, Soul_or_RnB = 10, Rock = 11,
             Urban = 12)
FORMATOS <- "\\.(mp3|wav|flac|m4a|aac|ogg|opus)$"

listar_canciones <- function(raiz) {
  # recursive = TRUE entra en todas las subcarpetas; rutas relativas a raiz
  rutas <- list.files(raiz, pattern = FORMATOS, recursive = TRUE,
                      ignore.case = TRUE)
  if (length(rutas) == 0) stop("No hay ningún audio dentro de: ", raiz)
  
  # (1 o 2)_.../(número del género)_.../canción
  patron <- "^(.*?/)?([12])_[^/]*/(\\d+)_[^/]*/.*$"
  encaja <- grepl(patron, rutas, perl = TRUE)
  nivel1 <- codigo <- rep(NA_integer_, length(rutas))
  nivel1[encaja] <- as.integer(sub(patron, "\\2", rutas[encaja], perl = TRUE))
  codigo[encaja] <- as.integer(sub(patron, "\\3", rutas[encaja], perl = TRUE))
  
  genero <- factor(codigo, levels = GENEROS, labels = names(GENEROS))
  if (anyNA(genero)) warning(sum(is.na(genero)), " audios sin género reconocido")
  
  data.frame(fichero = file.path(raiz, rutas), codigo = codigo,
             genero = genero, clasica = nivel1 == 1)
}


# 0. AUDITORÍA: mirar qué hay antes de tocar nada ------------------------------
auditar <- function(ficheros) {
  do.call(rbind, lapply(ficheros, function(f) {
    i <- tryCatch(av_media_info(f), error = function(e) NULL)
    ok <- !is.null(i) && !is.null(i$audio)
    data.frame(
      fichero  = f,
      legible  = ok,
      fs       = if (ok) i$audio$sample_rate[1] else NA,
      canales  = if (ok) i$audio$channels[1]    else NA,
      kbps     = if (ok) round(i$audio$bitrate[1] / 1000) else NA,
      duracion = if (ok) round(i$duration, 1)   else NA
    )
  }))
}


# 1-5. NORMALIZACIÓN DE UNA CANCIÓN -------------------------------------------
normalizar <- function(fichero, fs = FS_OBJ, rms_obj = RMS_OBJ,
                       umbral_db = UMBRAL_DB) {
  
  # 1. Mono, (L + R) / 2, y 2. remuestreo a fs con filtro paso bajo previo
  tmp <- tempfile(fileext = ".wav")
  on.exit(unlink(tmp))
  av_audio_convert(fichero, tmp, channels = 1, sample_rate = fs, verbose = FALSE)
  x <- readWave(tmp)@left / 2^15     # enteros de 16 bits -> [-1, 1]
  
  # 3. Quitar el offset de continua
  x <- x - mean(x)
  
  # 4. Recortar silencio SOLO al principio y al final (ventanas de 20 ms)
  wl <- round(0.02 * fs)
  nv <- length(x) %/% wl
  if (nv < 1) stop("Audio demasiado corto: ", fichero)
  energia <- colMeans(matrix(x[1:(nv * wl)], nrow = wl)^2)
  if (max(energia) == 0) stop("Audio en silencio: ", fichero)
  suena <- which(10 * log10(energia / max(energia) + 1e-12) > umbral_db)
  x <- x[((min(suena) - 1) * wl + 1):(max(suena) * wl)]
  
  # 5. Mismo RMS para todas: UNA ganancia constante por canción.
  #    Con 0.03 caben picos 33 veces mayores que el RMS sin recortarse en wav.
  x * rms_obj / sqrt(mean(x^2))
}


# 6. FRAGMENTOS ---------------------------------------------------------------
# Divide la canción en n partes iguales y coge el centro de cada una, así cubre
# el principio, la mitad y el final aunque dure 1 o 25 minutos. Si no caben n
# sin solaparse, coge los que quepan. Un fragmento por columna.
trocear <- function(x, fs = FS_OBJ, dur = DUR_SEG, n = N_SEG) {
  w <- round(dur * fs)
  n <- min(n, length(x) %/% w)
  if (n < 1) stop("Canción de menos de ", dur, " s")
  inicio <- floor((seq_len(n) - 0.5) * length(x) / n - w / 2)
  sapply(inicio, function(i) x[i + seq_len(w)])
}

# TRUE = train, FALSE = test. Reparte canciones enteras dentro de cada género.
separar_train <- function(canciones, p = P_TRAIN) {
  ave(canciones$codigo, canciones$codigo,
      FUN = function(g) sample(length(g)) <= round(p * length(g))) == 1
}

# Cuántos fragmentos sacar de cada canción. Necesita las columnas genero, train
# y duracion, es decir, se usa DESPUÉS de separar train y test por canción.
#   train: por_clase fragmentos en cada género, repartidos entre sus canciones
#   test:  n_test por canción en todos los géneros, sin equilibrar
repartir_fragmentos <- function(canciones, por_clase = POR_CLASE,
                                n_test = N_SEG, dur = DUR_SEG) {
  caben <- floor(0.95 * canciones$duracion / dur)   # margen por los silencios
  n <- pmin(n_test, caben)
  for (g in unique(as.character(canciones$genero))) {
    i <- which(canciones$train & canciones$genero == g)
    n[i] <- 0
    # por rondas: un fragmento más a cada canción hasta llegar a por_clase
    while ((faltan <- por_clase - sum(n[i])) > 0) {
      libres <- i[n[i] < caben[i]]
      if (length(libres) == 0) { warning(g, " no llega a ", por_clase); break }
      libres <- libres[sample.int(length(libres))]
      elegidas <- head(libres, faltan)
      n[elegidas] <- n[elegidas] + 1
    }
  }
  n
}


# 7. EXPORTAR: normaliza, trocea y guarda cada fragmento en un wav -------------
# Crea carpeta/0001_01.wav, 0001_02.wav... (canción_fragmento) y devuelve el
# índice, con una fila por fragmento. La columna id sirve para juntar después
# las características que calcule cada persona.
exportar_trozos <- function(canciones, raiz = NULL, carpeta = "trozos") {
  if (length(list.files(carpeta, pattern = "\\.wav$")) > 0)
    stop("Ya hay trozos en '", carpeta, "'. Borra esa carpeta para repetir.")
  dir.create(carpeta, showWarnings = FALSE, recursive = TRUE)
  rutas <- canciones$fichero
  if (!is.null(raiz)) {
    rel   <- sub("^.*?/(?=[12]_[^/]*/\\d+_)", "", rutas, perl = TRUE)
    rutas <- file.path(raiz, rel)
    # El zip trae algunos géneros en subcarpetas (11_rock/21_Soft Rock/...) y
    # limpias.rds no las incluye: se busca por carpeta de género + nombre
    perdidas <- which(!file.exists(rutas))
    if (length(perdidas) > 0) {
      clave <- function(r) paste(sub("^([^/]*/[^/]*)/.*$", "\\1", r), basename(r))
      hay   <- list.files(raiz, pattern = FORMATOS, recursive = TRUE,
                          ignore.case = TRUE)
      j     <- match(clave(rel[perdidas]), clave(hay))
      rutas[perdidas[!is.na(j)]] <- file.path(raiz, hay[j[!is.na(j)]])
    }
  }
  faltan <- sum(!file.exists(rutas))
  if (faltan > 0) stop("No se encuentran ", faltan, " audios. Revisa la ruta.")
  
  indice <- vector("list", nrow(canciones))
  for (i in seq_len(nrow(canciones))) {
    if (i %% 100 == 0) message(i, " de ", nrow(canciones), " canciones")
    if (canciones$n_frag[i] < 1) next
    seg <- tryCatch(trocear(normalizar(rutas[i]), n = canciones$n_frag[i]),
                    error = function(e) { message("Fallo en ", rutas[i], ": ",
                                                  conditionMessage(e)); NULL })
    if (is.null(seg)) next
    if (max(abs(seg)) > 1) message("Picos recortados en ", rutas[i])
    id <- sprintf("%04d_%02d", i, seq_len(ncol(seg)))
    for (k in seq_along(id)) {
      y <- pmax(pmin(round(seg[, k] * 2^15), 2^15 - 1), -2^15)
      writeWave(Wave(left = y, samp.rate = FS_OBJ, bit = 16),
                file.path(carpeta, paste0(id[k], ".wav")))
    }
    indice[[i]] <- data.frame(id = id, cancion = sprintf("%04d", i),
                              genero = canciones$genero[i],
                              train = canciones$train[i],
                              archivo = paste0(id, ".wav"))
  }
  do.call(rbind, indice)
}


# USO -------------------------------------------------------------------------
# limpias <- readRDS("limpias.rds")      # canciones ya auditadas y sin copias
# set.seed(123)
# limpias$train  <- separar_train(limpias)
# limpias$n_frag <- repartir_fragmentos(limpias)
# saveRDS(limpias, "limpias.rds")
#
# indice <- exportar_trozos(limpias, raiz = "ruta/a/los/audios")
# write.csv(indice, "indice_trozos.csv", row.names = FALSE)