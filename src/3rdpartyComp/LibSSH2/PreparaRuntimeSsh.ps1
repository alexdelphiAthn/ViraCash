param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('Win32', 'Win64')]
  [string]$Plataforma,
  [Parameter(Mandatory = $true)]
  [string]$Salida,
  [Parameter(Mandatory = $true)]
  [string]$CompiladorRecursos
)

$ErrorActionPreference = 'Stop'
$x64 = $Plataforma -eq 'Win64'
$arquitectura = if ($x64) { 'x86_64' } else { 'i686' }
$repositorio = if ($x64) { 'mingw64' } else { 'mingw32' }
$sufijoSsl = if ($x64) { '-x64' } else { '' }
$cache = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) `
  'viracash-dependencias/ssh'
$descargas = Join-Path $cache $repositorio
$archivos = Join-Path $Salida 'archivos'
$salidaSsh = Join-Path $archivos 'ssh'
New-Item -ItemType Directory -Force $descargas,$archivos,$salidaSsh | Out-Null

function Obtener-Sha256([string]$Ruta) {
  $algoritmo = [Security.Cryptography.SHA256]::Create()
  $entrada = [IO.File]::OpenRead($Ruta)
  try {
    [BitConverter]::ToString($algoritmo.ComputeHash($entrada)).Replace('-', '')
  }
  finally {
    $entrada.Dispose()
    $algoritmo.Dispose()
  }
}
$artefactos = @(
  @{
    Paquete = 'libssh2-1.11.1-4'
    Hash32 = '2934A035AAFB76256683FD322B1651CE10E455D0F9732BBB5FDAF23E072CD2D6'
    Hash64 = '8FFBE55F91BF85FDA6B52A40DB4D0EA100EFD68DC8C7AEDE21DB8CFDF0A9C50A'
    Archivos = @{ 'bin/libssh2-1.dll' = 'ssh/libssh2-1.dll'
      'share/licenses/libssh2/COPYING' = 'ssh/libssh2-LICENSE.txt' }
  },
  @{
    Paquete = 'openssl-4.1.1-2'
    Hash32 = 'B3B34E37702CFE8AC5E6BF89046D8E4D67982D8B93480E670D5C370487A71E5A'
    Hash64 = '6171594AC10C715C91B3681E20344C838235BDFC043CBADE3968349D1179BFB4'
    Archivos = @{ "bin/libcrypto-4$sufijoSsl.dll" = "ssh/libcrypto-4$sufijoSsl.dll"
      'share/licenses/openssl/LICENSE' = 'ssh/openssl4-LICENSE.txt' }
  },
  @{
    Paquete = 'openssl-3.6.5-1'
    Hash32 = '55AD858C1409AE964A03C0F2AACB3326FDE8C257B00579FD860E7AD030F2A7BF'
    Hash64 = '389D1AF21E99223D9E2CD32D4C073131B276DA85BE7636BD8D23571F6938864F'
    Archivos = @{ "bin/libcrypto-3$sufijoSsl.dll" = "libcrypto-3$sufijoSsl.dll"
      "bin/libssl-3$sufijoSsl.dll" = "libssl-3$sufijoSsl.dll"
      'share/licenses/openssl/LICENSE' = 'ssh/openssl3-LICENSE.txt' }
  },
  @{
    Paquete = 'zlib-1.4-2'
    Hash32 = 'D388D6147EF523B06FBEA758F130CFED821818749F9364A4BF21554732110F10'
    Hash64 = '2A065FB3311D6C08BD2C7431A092B912ADE08A83954474E06EA4EB0479D908CD'
    Archivos = @{ 'bin/libz-1.dll' = 'ssh/libz-1.dll'
      'share/licenses/zlib/LICENSE' = 'ssh/zlib-LICENSE.txt' }
  }
)
if (-not $x64) {
  $artefactos += @{
    Paquete = 'libgcc-16.2.0-7'
    Hash32 = 'A6681C159F7CF4224B582A70F2816E05AF2C89DFB9D407B26B817672CC95C943'
    Archivos = @{ 'bin/libgcc_s_dw2-1.dll' = 'ssh/libgcc_s_dw2-1.dll'
      'share/licenses/libgcc/COPYING.RUNTIME' = 'ssh/libgcc-EXCEPTION.txt'
      'share/licenses/libgcc/COPYING3' = 'ssh/libgcc-LICENSE.txt' }
  }
  $artefactos += @{
    Paquete = 'libwinpthread-git-12.0.0.r747.g1a99f8514-1'
    Hash32 = '98C3DECCF54869F4B0C98FDB22FB73E88CABB7FBA0FDBA85BBB1B2437D788171'
    Archivos = @{ 'bin/libwinpthread-1.dll' = 'ssh/libwinpthread-1.dll'
      'share/licenses/libwinpthread/COPYING' = 'ssh/libwinpthread-LICENSE.txt' }
  }
}

foreach ($entrada in $artefactos) {
  $paquete = "mingw-w64-$arquitectura-$($entrada.Paquete)-any.pkg.tar.zst"
  $archivo = Join-Path $descargas $paquete
  $hash = if ($x64) { $entrada.Hash64 } else { $entrada.Hash32 }
  if (-not (Test-Path -LiteralPath $archivo)) {
    $temporal = $archivo + '.' + [Guid]::NewGuid().ToString('N')
    curl.exe --fail --silent --show-error --location --max-time 120 `
      --output $temporal "https://repo.msys2.org/mingw/$repositorio/$paquete"
    if ($LASTEXITCODE -ne 0) { throw "No se pudo descargar $paquete." }
    if ((Obtener-Sha256 $temporal) -ne $hash) {
      throw "El SHA-256 de $paquete no coincide."
    }
    Move-Item -LiteralPath $temporal -Destination $archivo -Force
  }
  if ((Obtener-Sha256 $archivo) -ne $hash) {
    throw "El SHA-256 de $archivo no coincide."
  }

  $extraccion = Join-Path $descargas $entrada.Paquete
  New-Item -ItemType Directory -Force $extraccion | Out-Null
  $rutas = @($entrada.Archivos.Keys | ForEach-Object { "$repositorio/$_" })
  tar.exe -xf $archivo -C $extraccion @rutas
  if ($LASTEXITCODE -ne 0) { throw "No se pudo extraer $paquete." }
  foreach ($ruta in $entrada.Archivos.Keys) {
    Copy-Item -LiteralPath (Join-Path $extraccion "$repositorio/$ruta") `
      -Destination (Join-Path $archivos $entrada.Archivos[$ruta]) -Force
  }
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = Join-Path $Salida 'ViraCashSsh.zip'
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
[IO.Compression.ZipFile]::CreateFromDirectory($archivos, $zip)
$rc = Join-Path $Salida 'ViraCashSsh.rc'
Set-Content -LiteralPath $rc -Encoding Ascii `
  -Value 'VIRACASH_SSH_RUNTIME RCDATA "ViraCashSsh.zip"'
Push-Location $Salida
try {
  & $CompiladorRecursos '-foViraCashSsh.res' 'ViraCashSsh.rc'
  if ($LASTEXITCODE -ne 0) { throw 'No se pudo incrustar el runtime SSH.' }
}
finally {
  Pop-Location
}
