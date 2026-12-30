#' Centroide y bandwidth espectral de una señal, por ventanas de Hanning
#'
#' @param x    Vector con las amplitudes de la señal (no en dB).
#' @param fs   Frecuencia de muestreo (Hz).
#' @param wl_t Longitud de la ventana (segundos). Se convierte al número par
#'   de muestras inferior (0.1 s a 22050 Hz son 2204 muestras).
#' @param ovl  Solapamiento entre ventanas, entre 0 y 1 (sin incluir el 1).
#'
#' @return Vector con la media y la desviación típica, entre ventanas,
#'   del centroide y de la bandwidth (Hz).
#'   

spectral_centroid_and_bandwidth <- function(x, fs, wl_t = 0.1, ovl = 0.5) {
  wl <- 2 * floor(wl_t * fs / 2) # window length: segundos -> muestras
  stopifnot(wl >= 2, length(x) >= wl, ovl >= 0, ovl < 1)
  
  salto   <- max(1, round(wl * (1 - ovl)))
  inicios <- seq(1, length(x) - wl + 1, by = salto)
  
  # una ventana por columna
  tramas <- matrix(x[outer(0:(wl - 1), inicios, "+")], nrow = wl) * ftwindow(wl, wn = "hanning") # Cada columna son los índices de cada ventana
  
  k    <- seq_len(wl / 2) # Nos quedamos la mitad de indices (son los únicos que importan)
  amp  <- Mod(mvfft(tramas))[k, , drop = FALSE] # drop=F devuelve siempre una matriz
  frec <- (k - 1) * fs / wl
  
  total <- colSums(amp)
  cent  <- drop(frec %*% amp) / total             # NaN si hay silencio total
  desv  <- outer(frec, cent, "-")                 # f_k - C, una columna por ventana
  bw    <- sqrt(colSums(desv^2 * amp) / total)
  
  c(centroide_media = mean(cent, na.rm = TRUE),
    centroide_sd    = sd(cent,   na.rm = TRUE),
    bandwidth_media = mean(bw,   na.rm = TRUE),
    bandwidth_sd    = sd(bw,     na.rm = TRUE))
}