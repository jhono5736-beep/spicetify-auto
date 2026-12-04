# Spotify-Spicetify-Auto

**Automatización de Spicetify para Spotify en Windows mediante PowerShell.**

`Spotify-Spicetify-Auto` es un script que automatiza la aplicación de Spicetify después de las actualizaciones de Spotify.

Mediante el Programador de tareas de Windows, detecta cambios de versión, espera a que Spotify se cierre y ejecuta automáticamente `spicetify auto`.

El objetivo es mantener Spicetify funcionando después de las actualizaciones de Spotify sin necesidad de realizar el proceso manualmente.

## Características

- **Detección diaria:** comprueba si Spotify tiene una versión nueva una vez al día.
- **Inicio automático:** utiliza el Programador de tareas de Windows.
- **Ejecución silenciosa:** funciona sin mostrar ventanas durante las ejecuciones automáticas.
- **Espera inteligente:** espera a que Spotify se cierre antes de aplicar Spicetify.
- **Confirmación de cierre:** verifica que Spotify permanezca cerrado durante 5 segundos.
- **Tiempo máximo de espera:** hasta 12 horas por intento.
- **Registro de actividad:** almacena los resultados y errores en un archivo de registro.
- **Control de versiones:** marca una versión como procesada únicamente cuando la ejecución termina correctamente.
- **Ejecución forzada:** permite probar el proceso sin esperar una actualización real.

## Requisitos

- Windows 10 o Windows 11.
- PowerShell.
- Spotify instalado.
- Spicetify CLI instalado y configurado.
- Permisos para crear tareas en el Programador de tareas de Windows.

## Instalación

### 1. Descargar el script

Descarga `Spotify-Spicetify-Auto.ps1` y guárdalo en una carpeta de tu preferencia.

Por ejemplo:

```text
Descargas/
└── Spotify-Spicetify-Auto.ps1
```

### 2. Abrir PowerShell

Abre PowerShell en la carpeta donde guardaste el archivo.

Puedes hacerlo de las siguientes maneras:

- **Windows 11:** haz clic derecho en un espacio vacío de la carpeta y selecciona "Abrir en Terminal".
- **Windows 10:** mantén presionada la tecla Shift, haz clic derecho y selecciona "Abrir ventana de PowerShell aquí".
- **Alternativa:** abre PowerShell desde el menú Inicio y navega hasta la carpeta:

```powershell
cd $env:USERPROFILE\Downloads
```

### 3. Instalar la automatización

Ejecuta el siguiente comando:

```powershell
.\Spotify-Spicetify-Auto.ps1 -Install
```

Si la instalación se completa correctamente, aparecerá un mensaje de confirmación en verde indicando que la tarea `Spotify-Spicetify-Auto` fue creada.

### Problemas de ejecución

Si Windows muestra un error indicando que la ejecución de scripts está deshabilitada, utiliza:

```powershell
powershell -ExecutionPolicy Bypass -File .\Spotify-Spicetify-Auto.ps1 -Install
```

Este método no modifica permanentemente la política de ejecución de PowerShell.

Si Windows indica que el archivo está bloqueado por proceder de Internet, ejecuta primero:

```powershell
Unblock-File .\Spotify-Spicetify-Auto.ps1
```

Después, vuelve a ejecutar el comando de instalación.

## Funcionamiento

El script utiliza tres etapas principales:

### 1. Detección de actualizaciones

La tarea programada se ejecuta automáticamente cada vez que inicias sesión en Windows, con un retraso de un minuto.

Compara la versión instalada de `Spotify.exe` con la última versión procesada.

- Si no hay cambios, registra que la revisión del día se completó y finaliza.
- Si detecta una versión nueva, continúa con la siguiente etapa.
- En la primera ejecución, registra la versión actual sin ejecutar Spicetify.

### 2. Espera al cierre de Spotify

Cuando detecta una actualización, el script espera a que Spotify esté completamente cerrado.

Para confirmar el cierre, comprueba que Spotify permanezca cerrado durante 5 segundos.

El tiempo máximo de espera es de 12 horas.

Si Spotify permanece abierto durante ese periodo, el intento finaliza. El script podrá volver a comprobar la situación en el siguiente inicio de sesión.

### 3. Aplicación de Spicetify

Una vez confirmado el cierre de Spotify, ejecuta:

```powershell
spicetify auto
```

Este comando realiza las operaciones necesarias de Spicetify, incluyendo el respaldo cuando corresponde, la aplicación de los cambios y la apertura de Spotify.

La ejecución automática se realiza de forma oculta y su salida se almacena en `log.txt`.

La versión de Spotify solamente se marca como procesada cuando el comando termina correctamente.

## ¿Queda ejecutándose en segundo plano?

No de forma permanente.

El parámetro `-Install` únicamente registra una tarea en el Programador de tareas de Windows y finaliza. No deja ningún programa ejecutándose continuamente.

A partir de entonces:

| Situación | Comportamiento |
|---|---|
| Inicio de sesión | Windows ejecuta el script después de un minuto. |
| Sin actualizaciones | El script registra la revisión y termina. |
| Nueva versión detectada | Espera a que Spotify se cierre. |
| Spotify cerrado | Confirma el cierre y ejecuta `spicetify auto`. |
| Espera superior a 12 horas | Finaliza el intento y podrá reintentarlo en el siguiente inicio de sesión. |

Durante la espera por el cierre de Spotify, podrás observar un proceso `powershell.exe` en el Administrador de tareas.

Una vez finalizado el proceso, no queda ningún programa adicional ejecutándose.

## Parámetros disponibles

| Parámetro | Descripción |
|---|---|
| `-Install` | Crea o reemplaza la tarea programada. |
| `-Uninstall` | Elimina la tarea programada. |
| `-Force` | Omite la revisión diaria y la comparación de versiones para iniciar directamente la espera al cierre de Spotify. |

### Ejecución forzada

El parámetro `-Force` permite ejecutar el proceso manualmente sin esperar a una actualización real.

```powershell
.\Spotify-Spicetify-Auto.ps1 -Force
```

Es especialmente útil cuando Spotify ya se actualizó, pero Spicetify todavía no se ha aplicado a esa versión.

**Importante:** si acabas de instalar la automatización después de una actualización de Spotify, la primera ejecución habrá registrado la versión actual como procesada. Por eso, no debes esperar a la siguiente revisión automática para aplicar Spicetify a esa versión.

Para hacerlo inmediatamente:

1. Cierra Spotify.
2. Abre PowerShell en la carpeta del script.
3. Ejecuta `-Force`.
4. Espera a que finalice el proceso.

Si PowerShell bloquea la ejecución, utiliza:

```powershell
powershell -ExecutionPolicy Bypass -File .\Spotify-Spicetify-Auto.ps1 -Force
```

Durante la ejecución manual, la ventana permanecerá abierta mientras se realiza el proceso.

La aplicación de Spicetify puede tardar hasta 3 minutos. Al finalizar, Spotify debería abrirse automáticamente.

## Comprobar el funcionamiento

### Consultar la tarea programada

Para comprobar que la tarea se creó correctamente:

```powershell
Get-ScheduledTask -TaskName Spotify-Spicetify-Auto
```

También puedes encontrarla desde el menú Inicio buscando "Programador de tareas".

### Consultar los registros

El script almacena sus registros en:

```text
%LOCALAPPDATA%\SpotifyAutoSpicetify\log.txt
```

Para abrirlos directamente desde PowerShell:

```powershell
notepad "$env:LOCALAPPDATA\SpotifyAutoSpicetify\log.txt"
```

Después de una ejecución exitosa, deberías encontrar mensajes que indiquen:

- Que `spicetify auto` terminó correctamente.
- Que la versión de Spotify fue marcada como procesada.

Si aparece algún error, consulta este archivo para identificar el problema.

## Desinstalación

Para eliminar la automatización, ejecuta:

```powershell
.\Spotify-Spicetify-Auto.ps1 -Uninstall
```

Esto elimina la tarea programada y evita futuras ejecuciones automáticas.

Los archivos de registro y estado no necesariamente se eliminan con este proceso.

## Archivos de estado

El proyecto utiliza los siguientes archivos auxiliares:

| Archivo | Función |
|---|---|
| `Spotify-Spicetify-Auto.ps1` | Script principal. |
| `version.txt` | Almacena la última versión de Spotify procesada. |
| `estado.json` | Conserva el estado de las revisiones diarias. |
| `log.txt` | Registra las ejecuciones y la salida de Spicetify. |

Los archivos de estado y registros se almacenan en:

```text
%LOCALAPPDATA%\SpotifyAutoSpicetify\
```

## Limitaciones conocidas

- **Pruebas:** el script no ha sido probado en un entorno Windows durante su desarrollo.
- **Tiempo de ejecución:** se establece un límite de 3 minutos para `spicetify auto`. Si continúa ejecutándose, pero Spotify ya está abierto, se considera que el proceso terminó correctamente.
- **Sin verificación de personalizaciones:** no comprueba si los temas, extensiones o fragmentos de Spicetify siguen aplicados.
- **Dependencia de Spicetify:** necesita que Spicetify CLI esté correctamente instalado y configurado.
- **Revisión manual:** se recomienda consultar `log.txt` después de la primera actualización automática.

## Documentación oficial

- [Spicetify CLI – Commands](https://spicetify.app/docs/cli/commands)
- [Spicetify – Documentación oficial](https://spicetify.app/docs/)

---

**Nota:** La carpeta `respaldo` de versiones anteriores ya no forma parte del funcionamiento actual del proyecto y puede eliminarse.

## Licencia

Proyecto de uso personal y educativo. El código puede adaptarse y modificarse según las necesidades de cada usuario.
