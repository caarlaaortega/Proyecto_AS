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