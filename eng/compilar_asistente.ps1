param(
  [string]$CarpetaSalida,
  [switch]$BuildQA,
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
$indice = Join-Path $dcu 'IndiceViraCash.tsv'
& python (Join-Path $PSScriptRoot 'indice_asistente.py') $indice
if ($LASTEXITCODE -ne 0) { throw 'Error al generar el índice del asistente.' }
$winrt=Join-Path $env:SystemRoot 'Microsoft.NET\assembly\GAC_MSIL\System.Runtime.WindowsRuntime\v4.0_4.0.0.0__b77a5c561934e089\System.Runtime.WindowsRuntime.dll'
$metadatos=Get-ChildItem (Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\UnionMetadata') -Directory |
  Where-Object { $_.Name -match '^10\.0\.\d+\.\d+$' -and (Test-Path (Join-Path $_.FullName 'Windows.winmd')) } |
  Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (!$metadatos) { throw 'Faltan los metadatos de Windows 10 SDK para el OCR local.' }
$ocr=@("/r:$winrt","/r:System.Runtime.dll","/r:$($metadatos.FullName)\Windows.winmd")
$opciones = @("/resource:$indice,IndiceViraCash.tsv",'/nologo','/target:winexe','/platform:anycpu','/optimize+',
  '/codepage:65001', "/out:$salida\ViraCashIA.exe", "/win32icon:$raiz\viracash.ico",
  "/resource:$fuentes\GuiaParametros.tsv,GuiaParametros.tsv",
  "/resource:$fuentes\Actividad.xaml,Actividad.xaml",
  "/resource:$fuentes\Conexion.xaml,Conexion.xaml",
  "/resource:$fuentes\Chat.xaml,Chat.xaml", "/resource:$raiz\doc\MANUAL_IA.md,MANUAL_IA.md",
  '/r:System.dll','/r:System.Core.dll','/r:System.Security.dll','/r:System.Web.Extensions.dll',
  '/r:System.Drawing.dll','/r:System.Windows.Forms.dll','/r:System.Xaml.dll',
  '/r:System.Xml.dll','/r:System.Xml.Linq.dll','/r:System.IO.Compression.dll',
  '/r:System.Net.Http.dll',"/r:$net\WPF\System.Speech.dll","/r:$net\WPF\WindowsBase.dll",
  "/r:$net\WPF\PresentationFramework.dll","/r:$net\WPF\PresentationCore.dll")
if ($BuildQA) { $opciones += '/define:VIRACASH_BUILD_QA' }
Push-Location $fuentes
try {
  & (Join-Path $delphi "bin\$compilador") -B -Q "-U$lib" "-E$salida" "-N0$dcu" ViraCashMCP.dpr
  if ($LASTEXITCODE -ne 0) { throw 'Error al compilar ViraCashMCP.' }
  & "$net\csc.exe" @opciones @ocr DatosSensibles.cs Chat.cs ChatDictado.cs Actividad.cs ClienteMcp.cs PerfilIA.cs Conversacion.cs PedidosMargen.cs PedidoPdf.cs Referencia.cs Adjunto.cs Archivos.cs LibroExcel.cs ChatArchivos.cs ChatTutorial.cs
  if ($LASTEXITCODE -ne 0) { throw 'Error al compilar ViraCashIA.' }
  # El lector oficial se distribuye junto al ejecutable de ViraCash.
  $lector = 'ExtraerPedidoAlbionTesseract.exe'
  $origen = Join-Path $raiz "$Plataforma\Release\$lector"
  if ((Test-Path -LiteralPath $origen) -and
      ($origen -ne (Join-Path $salida $lector))) {
    Copy-Item -LiteralPath $origen -Destination $salida
  }
  if (-not (Test-Path -LiteralPath (Join-Path $salida $lector))) {
    Write-Warning 'Falta el OCR local de pedidos en la carpeta de salida.'
  }
  Write-Output "Asistente compilado en $salida"
} finally {
  Pop-Location
}
