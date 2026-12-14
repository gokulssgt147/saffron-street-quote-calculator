# Checks that Rohan's order still totals Rs 7,350 on the real quote page.
# Uses only Windows PowerShell and Microsoft Edge. It never changes index.html.
#
# As a Claude Code hook: reads the tool details from standard input.
#   Total right: says nothing, exit 0.
#   Total wrong, or the check could not run: message for Claude, exit 2.
#
# By hand:  powershell -ExecutionPolicy Bypass -File check-rohan.ps1 -Page C:\path\to\copy.html
param([string]$Page)

$ErrorActionPreference = 'Stop'
$expected = 'Rs 7,350'
$order = @(
    @{ name = 'Veg sandwich platter'; qty = 4 },
    @{ name = 'Paneer puff';          qty = 40 },
    @{ name = 'Chocolate brownie';    qty = 40 },
    @{ name = 'Masala chai flask';    qty = 4 }
)

# --- Decide whether there is anything to check ---
$stateFile = $null
if (-not $Page) {
    $Page = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\index.html'))
    $hook = $null
    try { $hook = [Console]::In.ReadToEnd() | ConvertFrom-Json } catch {}

    if (-not (Test-Path -LiteralPath $Page)) { exit 0 }
    $hash = (Get-FileHash -LiteralPath $Page).Hash
    $key = [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash(
        [Text.Encoding]::UTF8.GetBytes($Page.ToLower()))).Replace('-', '')
    $stateFile = Join-Path $env:TEMP "rohan-check-$key.txt"

    if ($hook -and $hook.tool_input.file_path) {
        # An edit tool: only care about index.html.
        if ([IO.Path]::GetFullPath($hook.tool_input.file_path) -ne $Page) { exit 0 }
    }
    elseif ((Test-Path -LiteralPath $stateFile) -and (Get-Content -LiteralPath $stateFile) -eq $hash) {
        # A command ran, but index.html is the same as last time.
        exit 0
    }
}

# --- Talk to Edge ---
$script:socket = $null
$script:messageId = 0

function Send-Edge($method, $params) {
    $script:messageId++
    $json = @{ id = $script:messageId; method = $method; params = $params } | ConvertTo-Json -Depth 5 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $limit = New-Object Threading.CancellationTokenSource 10000
    $script:socket.SendAsync((New-Object 'ArraySegment[byte]' -ArgumentList @(,$bytes)), 'Text', $true, $limit.Token).Wait()

    $buffer = New-Object byte[] 65536
    while ($true) {
        $stream = New-Object IO.MemoryStream
        do {
            $segment = New-Object 'ArraySegment[byte]' -ArgumentList @(,$buffer)
            $task = $script:socket.ReceiveAsync($segment, $limit.Token)
            $task.Wait()
            $stream.Write($buffer, 0, $task.Result.Count)
        } until ($task.Result.EndOfMessage)
        $reply = [Text.Encoding]::UTF8.GetString($stream.ToArray()) | ConvertFrom-Json
        if ($reply.id -eq $script:messageId) {
            if ($reply.error) { throw "Edge refused $method : $($reply.error.message)" }
            return $reply.result
        }
    }
}

function Invoke-Page($code) {
    $result = Send-Edge 'Runtime.evaluate' @{ expression = $code; returnByValue = $true }
    if ($result.exceptionDetails) { throw "The page could not run: $code" }
    return $result.result.value
}

$profileDir = Join-Path $env:TEMP ("rohan-edge-" + [Guid]::NewGuid().ToString('N'))
$edgeProcess = $null
$total = $null
$problem = $null

try {
    $edge = @(${env:ProgramFiles(x86)}, $env:ProgramFiles, $env:LOCALAPPDATA) |
        ForEach-Object { Join-Path $_ 'Microsoft\Edge\Application\msedge.exe' } |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $edge) { throw 'Microsoft Edge was not found.' }

    $url = ([Uri](Resolve-Path -LiteralPath $Page).ProviderPath).AbsoluteUri
    $edgeProcess = Start-Process $edge -PassThru -ArgumentList @(
        '--headless=new', '--disable-gpu', '--no-first-run', '--remote-debugging-port=0',
        "--user-data-dir=`"$profileDir`"", "`"$url`"")

    # Edge writes the port it chose into this file.
    $portFile = Join-Path $profileDir 'DevToolsActivePort'
    $target = $null
    $deadline = (Get-Date).AddSeconds(20)
    while (-not $target) {
        if ((Get-Date) -gt $deadline) { throw 'Edge did not open the page in time.' }
        Start-Sleep -Milliseconds 200
        try {
            $port = (Get-Content -LiteralPath $portFile)[0]
            $targets = Invoke-RestMethod "http://127.0.0.1:$port/json/list" -TimeoutSec 5
            $target = $targets | Where-Object { $_.type -eq 'page' -and $_.url -like 'file:*' } | Select-Object -First 1
        } catch {}
    }

    $script:socket = New-Object Net.WebSockets.ClientWebSocket
    $script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl, [Threading.CancellationToken]::None).Wait()

    while ((Invoke-Page 'document.readyState') -ne 'complete') {
        if ((Get-Date) -gt $deadline) { throw 'The page did not finish loading.' }
        Start-Sleep -Milliseconds 200
    }

    foreach ($line in $order) {
        # Find the quantity box by the item's name and click into it, then type.
        $found = Invoke-Page @"
(() => {
  const label = [...document.querySelectorAll('label')].find(l => l.textContent.startsWith('$($line.name)'));
  if (!label || !label.control) return false;
  label.control.focus();
  label.control.select();
  return true;
})()
"@
        if (-not $found) { throw "No quantity box found for '$($line.name)'." }
        Send-Edge 'Input.insertText' @{ text = "$($line.qty)" } | Out-Null
    }

    $total = Invoke-Page "document.querySelector('main [data-total=total]').textContent"
}
catch {
    $problem = $_.Exception.GetBaseException().Message
}
finally {
    # Close only the Edge that this script started.
    if ($script:socket) {
        try { Send-Edge 'Browser.close' @{} | Out-Null } catch {}
        $script:socket.Dispose()
    }
    if ($edgeProcess -and -not $edgeProcess.WaitForExit(5000)) {
        try { $edgeProcess.Kill() } catch {}
    }
    foreach ($try in 1..10) {
        try { Remove-Item -LiteralPath $profileDir -Recurse -Force; break } catch { Start-Sleep -Milliseconds 300 }
    }
}

# --- Report ---
if ($problem) {
    [Console]::Error.WriteLine("Rohan's order check could not run: $problem Tell the user the total has not been checked.")
    exit 2
}

# Remember this version so it is not checked again until index.html changes.
if ($stateFile) { Set-Content -LiteralPath $stateFile -Value $hash }

if ($total -ne $expected) {
    $got = if ($total) { $total } else { 'no total at all' }
    [Console]::Error.WriteLine("Rohan's order check FAILED: the page shows $got, but it should show $expected (4 veg sandwich platters, 40 paneer puffs, 40 chocolate brownies, 4 masala chai flasks). Tell the user the total you got.")
    exit 2
}
exit 0
