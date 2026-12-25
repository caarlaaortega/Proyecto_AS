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
