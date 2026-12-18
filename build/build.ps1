# ServitudeNet build script.
# Builds: Papyrus include environment, patched Petplay scripts, bridge scripts,
# the esp (via Spriggit), the SkyrimNet layer, and a dist zip.
#
# Usage (from anywhere):
#   powershell -ExecutionPolicy Bypass -File "E:\Claude skyrim mods\MothrasPetplayAI\build\build.ps1"
#   ... build.ps1 -CompileOnly     stop after the Papyrus step: no esp, layer or zip (a quick check while editing)
#
# Tools come from the local SkyrimNet tutorial repo. Spriggit downloads its
# serializer from NuGet on first use (needs internet + .NET SDK).
#
# NOTE: keep this file ASCII-only. Windows PowerShell 5.1 reads a .ps1 without
# a BOM as ANSI, which mangles non-ASCII text.

param([switch]$CompileOnly)

$ErrorActionPreference = "Stop"

# --- version (zip name and manifest must stay in step) ---
$Version = "0.24.4"

# --- names the player sees: the esp, the archive, the SkyrimNet plugin id (also its folder name) and the Magelight page id
# (also its folder name). Scripts (MPN_*, plus SN_Furniture), StorageUtil keys and the quest's editor ID keep their names:
# saves depend on them.
$ModName = "ServitudeNet"
$LayerId = "loyt.servitudenet"

# --- paths (edit if you rename folders) ---
# This script lives in <Workspace>\MothrasPetplayAI\build\ -> workspace is two levels up.
$Root       = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Project    = Split-Path -Parent $PSScriptRoot
$Tutorial   = Join-Path $Root "Tutorial-SkyrimNet-ExamplePlugin-main\SkyrimNet-ExamplePlugin-main"
$PetplaySrc = Join-Path $Root "Mothras Petplay5.16.2\Scripts\Source"
$DDNG       = Join-Path $Root "Skyrim mods\Devious Devices NG\Source\Scripts"
$Zaz        = Join-Path $Root "Skyrim mods\ZaZ Animation Pack\Source\Scripts"
$Leash      = Join-Path $Root "Skyrim mods\LeashFramework 1.1.8\00_Core\Source\Scripts"
$SkyUI      = Join-Path $Root "Skyrim mods\SkyUI SDK-12604-1-0-1774393133\Scripts\Source"
$Magelight  = Join-Path $Root "MagelightUI 1.11.0 193303 1.11.0 2026-12-06T03-39Z Ks18nTeu1\Source\Scripts"
$Vanilla    = Join-Path $Tutorial "third_party\papyrus-headers"
$SdkPap     = Join-Path $Tutorial "sdk\papyrus"

$Compiler   = Join-Path $Tutorial "external-tools\papyrus-compiler_2026_03_15\papyrus-compiler\papyrus.exe"
$Spriggit   = Join-Path $Tutorial "external-tools\SpriggitCLI-0.41.0\Spriggit.CLI.exe"
$Validate   = Join-Path $Root "skyrimnet-devkit-1.1.1\tools\content-validate.exe"

$Include    = Join-Path $PSScriptRoot "include"     # headers (never compiled)
$Src        = Join-Path $PSScriptRoot "src"         # scripts to compile
$OutScripts = Join-Path $Project ("dist\" + $ModName + "\Scripts")
$OutEsp     = Join-Path $Project ("dist\" + $ModName)
$EspName    = $ModName + ".esp"
$Layer      = Join-Path $Project ("layer\" + $LayerId)
$OutLayer   = Join-Path $OutEsp ("SKSE\Plugins\SkyrimNet\external\" + $LayerId)
$MagelightUi = Join-Path $Project "magelight"   # Data\Magelight\<modId>\ of the events panel
$OutMagelight = Join-Path $OutEsp "Magelight"

Write-Host "workspace: $Root"
Write-Host "project:   $Project"

# A clean output folder first: a file of an earlier build whose source is gone (a layer under an
# old id, a renamed page) must not be zipped a second time beside the new one.
if (Test-Path $OutEsp) { Remove-Item -Recurse -Force $OutEsp }

foreach ($p in @($Compiler, $Spriggit)) {
    if (-not (Test-Path $p)) { throw "tool not found: $p" }
}
foreach ($p in @($PetplaySrc, $Vanilla, $SdkPap, $DDNG, $Zaz, $Leash, $SkyUI, $Magelight, (Join-Path $Project "headers"), (Join-Path $Project "patch"), (Join-Path $Project "scripts"))) {
    if (-not (Test-Path $p)) { Write-Warning "missing folder: $p" }
}

# --- 1. include environment (copy order matters: later copies win) ---
foreach ($d in @($Include, $Src)) {
    if (Test-Path $d) { Remove-Item -Recurse -Force $d }
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

function Copy-Psc($from, $what) {
    if (-not (Test-Path $from)) { return }
    Get-ChildItem -Path $from -Filter "*.psc" -Recurse | ForEach-Object {
        Copy-Item $_.FullName -Destination (Join-Path $Include $_.Name) -Force
    }
    Write-Host "include += $what"
}

Copy-Psc $Vanilla                     "tutorial headers (vanilla/SKSE/PapyrusUtil)"
Copy-Psc $SdkPap                      "SkyrimNetApi"
Copy-Psc $DDNG                        "Devious Devices NG"
Copy-Psc $Zaz                         "ZaZ Animation Pack"
Copy-Psc $Leash                       "LeashFramework"
Copy-Psc $SkyUI                       "SkyUI SDK"
Copy-Psc $Magelight                   "Magelight UI (header only: Magelight.psc, never compiled - the plugin ships its own)"
Copy-Psc $PetplaySrc                  "Mothra's Petplay sources"
Copy-Psc (Join-Path $Project "headers") "reconstructed headers"
Copy-Psc (Join-Path $Project "patch")   "Petplay PATCH (overrides sources)"

# --- 2. compile: patch + bridge ---
Get-ChildItem (Join-Path $Project "patch") -Filter "*.psc" |
    ForEach-Object { Copy-Item $_.FullName -Destination $Src }
Get-ChildItem (Join-Path $Project "scripts") -Filter "*.psc" |
    ForEach-Object { Copy-Item $_.FullName -Destination $Src }

if (Test-Path $OutScripts) { Remove-Item -Recurse -Force $OutScripts }
New-Item -ItemType Directory -Force -Path $OutScripts | Out-Null

& $Compiler compile -nocache -h "$Include" -i "$Src" -o "$OutScripts"
if ($LASTEXITCODE -ne 0) { throw "papyrus compilation failed" }
Write-Host ("compiled: " + (Get-ChildItem $OutScripts -Filter *.pex).Count + " scripts")
# Magelight.psc is a compile-time header. Its .pex belongs to the Magelight plugin alone: ours must never ship.
if (Test-Path (Join-Path $OutScripts "Magelight.pex")) { throw "Magelight.pex got compiled - remove it from the output" }
# The same for the Papyrus Extender header SN_Furniture compiles against (it arrives with the tutorial headers):
# its .pex belongs to that plugin alone.
if (Test-Path (Join-Path $OutScripts "PO3_SKSEFunctions.pex")) { throw "PO3_SKSEFunctions.pex got compiled - remove it from the output" }
if ($CompileOnly) { Write-Host "compile-only: stopping after the Papyrus step"; return }

# --- 3. esp via Spriggit ---
New-Item -ItemType Directory -Force -Path $OutEsp | Out-Null
& $Spriggit convert-to-plugin -i (Join-Path $Project "spriggit\ServitudeNet") -o (Join-Path $OutEsp $EspName)
if ($LASTEXITCODE -ne 0) { throw "Spriggit failed to build the esp" }
Write-Host "esp built: $OutEsp\$EspName"

# --- 3b. Magelight UI page (Data\Magelight\<modId>\manifest.json + views) ---
if (Test-Path $OutMagelight) { Remove-Item -Recurse -Force $OutMagelight }
New-Item -ItemType Directory -Force -Path $OutMagelight | Out-Null
Copy-Item -Recurse -Path (Join-Path $MagelightUi "*") -Destination $OutMagelight
# The build tools drop an empty ".papyrus" into the folder they are launched from; it is no page content.
if (Test-Path (Join-Path $OutMagelight ".papyrus")) { Remove-Item -Recurse -Force (Join-Path $OutMagelight ".papyrus") }
Write-Host "Magelight page copied: $OutMagelight"

# --- 4. SkyrimNet layer ---
if (Test-Path $OutLayer) { Remove-Item -Recurse -Force $OutLayer }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutLayer) | Out-Null
Copy-Item -Recurse $Layer $OutLayer
if (Test-Path $Validate) {
    & $Validate $OutLayer
    Write-Host "content-validate finished (see output above)"
} else {
    Write-Warning "content-validate.exe not found: $Validate"
}

# --- 5. zip ---
$Zip = Join-Path $Project ("dist\" + $ModName + "-" + $Version + ".zip")
if (Test-Path $Zip) { Remove-Item $Zip -Force }
Compress-Archive -Path (Join-Path $OutEsp "*") -DestinationPath $Zip
Write-Host "done: $Zip"
