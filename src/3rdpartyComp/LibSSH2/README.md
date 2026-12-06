# Túnel SSH para MySQL y MariaDB en ViraCash

En la ventana de inicio, abre **Configuración BBDD → Túnel SSH**.
Activa el túnel, indica el servidor SSH y su puerto, usuario, contraseña y
huella ED25519 SHA256 confirmada. En **Configuración BBDD**, deja en
**Host** y **Puerto** el destino MySQL tal como se alcanza desde el
servidor SSH. Pulsa **Probar conexión** para verificar y guardar el perfil.
Al editar una contraseña existente, un campo vacío conserva la guardada.

El perfil admite estas claves en `[ConnData]`:

| Clave | Valor |
| --- | --- |
| `ssh` | `true` o `false`. Por defecto, conexión directa. |
| `hostssh` | Nombre del servidor SSH. |
| `portssh` | Puerto SSH. El valor predeterminado es 22. |
| `userssh` | Usuario SSH. |
| `passh` | Contraseña SSH cifrada con el mismo formato AES de `PasswordEn`. |
| `huellassh` | Huella confirmada en formato `SHA256:...` de la clave ED25519. |

ViraCash verifica la huella antes de autenticar el usuario SSH. UniDAC
también negocia TLS con MySQL. La fábrica reutiliza el túnel y abre un
canal dentro de esa sesión SSH por cada conexión MySQL local, incluidas
las conexiones auxiliares de UniDAC.

## Compilación y distribución

El proyecto incorpora en `vcash.exe` los binarios y las licencias de
libssh2, OpenSSL, zlib y el runtime de GCC requerido en Win32. El script
[PreparaRuntimeSsh.ps1](PreparaRuntimeSsh.ps1) descarga los paquetes
fijados de [MSYS2](https://repo.msys2.org/mingw/), verifica su SHA-256 y
genera el recurso para cada arquitectura. MSBuild lo incorpora tanto en
Win32 como en Win64.

Al activar SSH, ViraCash prepara las bibliotecas junto a sus licencias en
la carpeta del usuario de Windows `%LOCALAPPDATA%\viracash\runtime-ssh`.
El ejecutable contiene todo lo necesario para ese paso.
