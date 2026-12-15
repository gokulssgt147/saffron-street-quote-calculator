# Pretends to send a quote to a customer.
# It only saves a text file in the "outbox" folder next to this script.
# It never sends an email or contacts anything outside this computer.
#
# Example:
#   powershell -ExecutionPolicy Bypass -File .\send-quote.ps1 -CustomerName "Rohan" -Total 7350
param(
    [Parameter(Mandatory)][Alias('Name')][string]$CustomerName,
    [Parameter(Mandatory)][ValidateRange(0, [double]::MaxValue)][decimal]$Total
)

$ErrorActionPreference = 'Stop'
$name = $CustomerName.Trim()
if (-not $name) { throw 'Please give the customer a name.' }

$outbox = Join-Path $PSScriptRoot 'outbox'
New-Item -ItemType Directory -Force -Path $outbox | Out-Null

# Rupees with Indian commas (1,00,000); paise only when there are some.
$digits = if ($Total -eq [decimal]::Truncate($Total)) { 'N0' } else { 'N2' }
$money = 'Rs ' + $Total.ToString($digits, [Globalization.CultureInfo]::GetCultureInfo('en-IN'))

$now = Get-Date
$safeName = ($name -replace '[^\p{L}\p{N}]+', '-').Trim('-')
if (-not $safeName) { $safeName = 'customer' }
$baseName = '{0}_{1}' -f $now.ToString('yyyy-MM-dd_HH-mm-ss'), $safeName
$path = Join-Path $outbox "$baseName.txt"
for ($i = 2; Test-Path -LiteralPath $path; $i++) { $path = Join-Path $outbox "$baseName-$i.txt" }

$text = @"
*** PRETEND SEND - NO EMAIL WAS SENT ***

Saffron Street Bakery - Catering quote
Saved:    $($now.ToString('d MMMM yyyy, h:mm tt'))
Customer: $name
Total to pay: $money (GST included)
"@
Set-Content -LiteralPath $path -Value $text -Encoding UTF8

Write-Host "Pretend-sent quote for $name ($money). Saved as: $path"
