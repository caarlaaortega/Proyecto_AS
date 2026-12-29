# Proyecto Análisis de Señales
Proyecto de Análisis de Señales centrado en la extracción de características de datos de canciones, y clasificación del género musical.

# Descargar datos

Crear un virtual environment de python e instalar las dependencias:

```
python -m venv .venv
```

> [!NOTE]
> En macOS (y en algunas distribuciones de Linux) puede que el comando sea `python3` en lugar de `python`.

Activar el environment:

**Linux / macOS** (bash, zsh):
```
source .venv/bin/activate
```

**Windows** (PowerShell):
```
.venv\Scripts\Activate.ps1
```

**Windows** (cmd):
```
.venv\Scripts\activate.bat
```

> [!TIP]
> Si PowerShell muestra un error de que la ejecución de scripts está deshabilitada, ejecuta primero:
> ```
> Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
> ```

Instalar las dependencias necesarias para descargar los datos y ejecutar la libreta:

```
pip install "modelscope[framework]" ipykernel
```

Para salir del environment, en cualquier sistema (opcional):
```
deactivate
```

Finalmente, solo queda abrir la libreta `download_data.ipynb` y ejecutar la única celda que hay.

> [!WARNING]
> **Son casi 14 GB de datos, la descarga puede tardar mucho tiempo.**


# Obtener conjunto de training y test

Primeramente, metemos las canciones "Urbanas" en una carpeta nueva en la ruta `./data/audio/2_non-classic/12_urban` e incluye el contenido de [este enlace](https://we.tl/t-CzyNDnU1LOrzAaWi)

La estructura en carpetas debe ser:
- Para todas las canciones: `./data/audio`
- Para las funciones de normalizar: `./normalizar`


### Contexto

En la carpeta normalizar encontramos dos scripts `normaliza_audio.R` y `exe_normalizar.R` cuyas funcionalidades están en `obtener_fragmentos.Rmd`, aproximadamente. 
Por tanto, lo que tendréis que correr para obtener los trozos de las canciones en training y test es el `obtener_fragmentos.Rmd`.

Existe un archivo también que se llama `limpias.rds` donde se guarda información básica de cada canción y si pertenece o no al conjunto de train.

### Cómo funciona?

Cargamos las funciones que nos ayudan a normalizar las canciones y también cargamos el .rds. 

En primer lugar, vemos qué proporciones de géneros existe y notamos que están muy desproporcionadas. Pero no hay ningún problema pues al dividir en segmentos de 5 segundos cada canciones sí que podemos equilibrar las clases.

Cuando ejecutemos la segunda celda (que tarda bastante) estaremos troceando todas las canciones. En principio, podéis ignorar todas las salidas que vayan saliendo de avisos y meirdas (está todo bien); lo importante es que os salgan que se han usado 2005 canciones

Recordamos que la info de train y test está en el .rds o en su defecto en el .csv que nos va a crear esa celda. Por tanto, separamos todas las canciones ahora.

# Disclaimer

Para la extracción de caracaterísticas te recomiendo que no cargues todos los audios a la vez porque ocuparían unos 11 GB de memoria. Léelos de uno en uno, calcula lo que necesites y quédate solo con el resultado.

# Explicación del código

Javi ya ha hecho un primer pre-procesado por su cuenta que no hace falta que corra el usuario. Al ejecutar `exe_normaliza.R`, se genera un `limpias.rds` con los índices de las canciones, y donde ya se ha hecho un split en train/test de 70%/30%.

Así, el usuario sólo tiene que ejecutar `obtener_fragmentos.Rmd`. 

## obtener_fragmentos.Rmd

Aquí se hace una llamada a `exportar_trozos()`, que hace:

> For each song in limpias
> 
> It first normalizes the audio with normalizar():
> - Converts it to mono at 22050 Hz.
> - Removes any constant offset, so the signal is centred on 0.
> - Trims silence at the start and end only.
> - Scales it so every song has the same average loudness (RMS 0.03). This stops a classifier from telling genres apart just by recording volume.
> 
> Then it cuts the clips with trocear(). The song is divided into n_frag equal parts, and the middle 5 seconds of each part are kept. The clips therefore cover the whole song without overlapping. For example, a 180 s song with n_frag = 6 gives six 30 s parts, and the first clip is seconds 12.5 to 17.5.

Notar que la división en train/test se ha hecho ANTES de preprocesar (normalizar y trocear) los datos. Explicación:

> Both splits are stratified by song (70% of each genre in train, 30% in test). What you see in the plots is that train is also balanced and test is not.
>
> - Train is balanced because every genre gets exactly 1280 clips, with more clips per song for the smaller genres.
> - Test is unbalanced because every song gives 6 clips, so genres with more songs have more clips (Rock 720, Symphony 180).

Es decir, cada género está dividido en la misma proporción en train/test, y luego train se ha balanceado pero test no.

> *The usual rule*: test should reflect the data you expect the model to face, and you handle imbalance through the metric. Balancing is mainly a training technique, because it changes what the model learns. In test it only changes how much each genre counts in the score.