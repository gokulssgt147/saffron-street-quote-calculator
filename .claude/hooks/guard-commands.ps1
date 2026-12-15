# Guardrails that run BEFORE Claude runs a shell command in this project.
# Claude Code passes the command in on standard input; this script answers with
# "ask" (stop and ask the user), "deny" (block it), or says nothing (allow).
#
#   1. send-quote.ps1 -> always ask first, showing the customer and the total.
#   2. send-quote.ps1 with a total over Rs 10,000 -> blocked (Meena sends big quotes).
#   3. Any command that deletes index.html -> blocked.
#
# By hand:  '{"tool_input":{"command":"..."}}' | powershell -File guard-commands.ps1

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false } catch {}

$limit = 10000
$india = [Globalization.CultureInfo]::GetCultureInfo('en-IN')

function Reply($decision, $reason) {
    @{ hookSpecificOutput = @{
        hookEventName            = 'PreToolUse'
        permissionDecision       = $decision
        permissionDecisionReason = $reason
    } } | ConvertTo-Json -Depth 4 -Compress
    exit 0
}

function Format-Rupees([decimal]$amount) {
    $digits = if ($amount -eq [decimal]::Truncate($amount)) { 'N0' } else { 'N2' }
    return 'Rs ' + $amount.ToString($digits, $india)
}

# Read standard input directly as UTF-8 (works with or without a console window).
$reader = New-Object IO.StreamReader([Console]::OpenStandardInput(), (New-Object Text.UTF8Encoding $false))
try { $command = ($reader.ReadToEnd() | ConvertFrom-Json).tool_input.command } catch { $command = $null }
if (-not $command) { exit 0 }

# --- Guardrail 3: deleting index.html ---
$deleteWord = '(?i)(?<![\w-])(rm|del|erase|ri|rd|rmdir|unlink|Remove-Item)(?![\w-])|git\s+(rm|clean)|[:.]Delete\(|os\.(remove|unlink)|shutil\.rmtree'
$hitsIndex  = '(?i)index\.html?\b|index\*|\*\.html?\b'
if ($command -match $deleteWord -and $command -match $hitsIndex) {
    Reply 'deny' 'Blocked: index.html is the whole quote page, so no command may delete it. Tell the user this was blocked.'
}

# --- Guardrails 1 and 2: send-quote.ps1 ---
$at = $command.IndexOf('send-quote.ps1', [StringComparison]::OrdinalIgnoreCase)
if ($at -ge 0) {
    $rest = $command.Substring($at + 'send-quote.ps1'.Length)
    $rest = ($rest -split '[;|&\r\n]', 2)[0]    # stop at the end of this one command

    $customer = $null; $totalText = $null; $positional = @()
    $tokens = [regex]::Matches($rest, '"[^"]*"|''[^'']*''|\S+') | ForEach-Object { $_.Value }
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $t = $tokens[$i]
        if ($t -match '^(?i)-(Na\w*|Cu\w*)(?::(.+))?$') {
            $customer = if ($Matches[2]) { $Matches[2] } elseif ($i + 1 -lt $tokens.Count) { $tokens[++$i] }
        }
        elseif ($t -match '^(?i)-(To\w*)(?::(.+))?$') {
            $totalText = if ($Matches[2]) { $Matches[2] } elseif ($i + 1 -lt $tokens.Count) { $tokens[++$i] }
        }
        elseif ($t -notmatch '^-') { $positional += $t }
    }
    if (-not $customer -and $positional.Count -ge 1) { $customer = $positional[0] }
    if (-not $totalText -and $positional.Count -ge 2) { $totalText = $positional[1] }

    if ($customer) { $customer = $customer.Trim('"', "'") } else { $customer = '(could not read the name)' }

    $amount = [decimal]0
    $clean = if ($totalText) { ($totalText.Trim('"', "'") -replace '(?i)^rs\.?', '' -replace ',', '').Trim() } else { '' }
    if (-not [decimal]::TryParse($clean, 'Number', [Globalization.CultureInfo]::InvariantCulture, [ref]$amount)) {
        Reply 'deny' "Blocked: could not read the total in this send-quote command, so it cannot be checked against the Rs $($limit.ToString('N0', $india)) limit. Use a plain number, like -Total 7350."
    }

    if ($amount -gt $limit) {
        Reply 'deny' "Blocked: the quote for $customer is $(Format-Rupees $amount), over Rs $($limit.ToString('N0', $india)). Meena sends big quotes herself. Tell the user this was blocked."
    }
    Reply 'ask' "send-quote.ps1 will pretend-send a quote. Customer: $customer. Total: $(Format-Rupees $amount). Go ahead?"
}

exit 0
