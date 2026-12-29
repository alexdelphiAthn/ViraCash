param(
  [string]$CarpetaSalida,
  [ValidateSet('Win32', 'Win64')][string]$Plataforma = 'Win64'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $CarpetaSalida) {
  $CarpetaSalida = Join-Path $raiz "build\piloto-ia\bin\$Plataforma\Release"
}
$salida = [IO.Path]::GetFullPath($CarpetaSalida)
$fuentes = Join-Path $raiz 'src\Asistente'
$dcu = Join-Path $raiz "build\asistente\dcu\$Plataforma"
foreach ($destino in @($salida, $dcu)) {
  [void][IO.Directory]::CreateDirectory($destino)
}
$delphi = @($env:VIRACASH_DELPHI_ROOT, $env:FACTUZAM_DELPHI_ROOT,
  $env:BDS) | Where-Object { $_ } | Select-Object -First 1
if (-not $delphi) { throw 'Falta el entorno de Delphi.' }
$compilador = if ($Plataforma -eq 'Win32') { 'dcc32.exe' } else { 'dcc64.exe' }
$lib = Join-Path $delphi "lib\$Plataforma\release"
$net = Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v4.0.30319'
$opciones = @('/nologo','/target:winexe','/platform:anycpu','/optimize+',
  '/codepage:65001', "/out:$salida\ViraCashIA.exe", "/win32icon:$raiz\viracash.ico",
  "/resource:$fuentes\Chat.xaml,Chat.xaml", "/resource:$raiz\doc\MANUAL_IA.md,MANUAL_IA.md",
  '/r:System.dll','/r:System.Core.dll','/r:System.Web.Extensions.dll',
  '/r:System.Drawing.dll','/r:System.Windows.Forms.dll','/r:System.Xaml.dll',
  '/r:System.Net.Http.dll',"/r:$net\WPF\WindowsBase.dll",
  "/r:$net\WPF\PresentationFramework.dll","/r:$net\WPF\PresentationCore.dll")
Push-Location $fuentes
try {
  & (Join-Path $delphi "bin\$compilador") -B -Q "-U$lib" "-E$salida" "-N0$dcu" ViraCashMCP.dpr
  if ($LASTEXITCODE -ne 0) { throw 'Error al compilar ViraCashMCP.' }
  & "$net\csc.exe" @opciones Chat.cs ClienteMcp.cs PerfilIA.cs Conversacion.cs
  if ($LASTEXITCODE -ne 0) { throw 'Error al compilar ViraCashIA.' }
  Write-Output "Asistente compilado en $salida"
} finally {
  Pop-Location
}
