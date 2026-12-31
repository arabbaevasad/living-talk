# The speech program of "Not friends, enemies: living talk".
# It starts a small language model on this computer and passes questions and answers between it and the game through
# text files in Zomboid\mod_storage. Nothing is sent over the network except the one-time download of the model itself.
param(
    [string]$Zomboid = "$env:USERPROFILE\Zomboid",      # the game's folder with saves; change it if you use -cachedir
    [string]$Data = "$env:LOCALAPPDATA\NotFriendsMind",  # where the model is kept
    [string]$Model = "",                                 # another .gguf file, if you have a better one
    [switch]$Cpu,                                        # leave the graphics card to the game
    [switch]$Yes,                                        # download without asking
    [int]$Port = 8817
)
$ErrorActionPreference = 'Stop'
$ru = (Get-Culture).TwoLetterISOLanguageName -eq 'ru'
function Say($r, $e, $color = 'Gray') { Write-Host $(if ($ru) { $r } else { $e }) -ForegroundColor $color }

$Runner = @{ url = 'https://github.com/ggml-org/llama.cpp/releases/download/b13849/llama-b13849-bin-win-vulkan-x64.zip'
             sha = 'e87cdba2c19e0def7b3ac4ae7f7917f2ca8222f25e1ec75527c4a260d2eb45a9'; mb = 31 }
# Gemma 4 E2B by Google, Apache 2.0, made small by Unsloth
$Weights = @{ url = 'https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF/resolve/0314792d7f1f7e229411f620751375812bb9faf2/gemma-4-E2B-it-Q4_K_M.gguf'
              sha = '740185b21d22ceb83a11c3aa62ad5842ef32c70f6096d756bbee85a1e4ec34b8'; mb = 3107; file = 'gemma-4-E2B-it-Q4_K_M.gguf' }

# A small addition to that very model, taught on phrases written for this mod. It helps to understand what the player
# means and is switched off for the answers, because the untouched model talks better.
$Meaning = Join-Path $PSScriptRoot 'meaning.gguf'

# where the game keeps the files of a mod: since 42.23 each has its own folder, before that all shared one
$places = @((Join-Path $Zomboid 'mod_storage\militaryjuntamind'), (Join-Path $Zomboid 'Lua'))
$utf8 = New-Object System.Text.UTF8Encoding $false

# Fetches a file once and checks that it is the right one.
function Get-Part($part, $target) {
    if (Test-Path $target) { return }
    $half = "$target.part"
    Say "Скачиваю: $($part.url)" "Downloading: $($part.url)"
    & curl.exe -L --fail --retry 3 -C - -o $half $part.url
    if ($LASTEXITCODE -ne 0) { throw 'download failed' }
    if ((Get-FileHash $half -Algorithm SHA256).Hash -ne $part.sha) {
        Remove-Item $half
        throw 'the downloaded file is damaged, start the program again'
    }
    Move-Item $half $target
}

# Written without locking anybody out: the game may be reading this very moment. It waits for the last line anyway.
function Write-Shared($path, $text) {
    $s = New-Object IO.FileStream $path, 'OpenOrCreate', 'Write', 'ReadWrite'
    $b = $utf8.GetBytes($text)
    $s.SetLength(0)
    $s.Write($b, 0, $b.Length)
    $s.Close()
}

function Write-Everywhere($name, $text) { foreach ($p in $places) { if (Test-Path $p) { Write-Shared (Join-Path $p "MJMind_$name.txt") $text } } }

# The newest question file, or nothing.
function Find-Question {
    $places | ForEach-Object { Get-Item (Join-Path $_ 'MJMind_ask.txt') -ErrorAction SilentlyContinue } | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
}

function Read-Question($ask) {
    try {
        $s = New-Object IO.FileStream $ask, 'Open', 'Read', 'ReadWrite'
        $r = New-Object IO.StreamReader $s, $utf8
        $text = $r.ReadToEnd()
        $r.Close()
        return $text -replace "`r", ''
    } catch { return '' }
}

# What the player means may be said only in this form.
$grammar = 'root ::= "{\"intent\":\"" (("how" | "self" | "news" | "praise" | "joke" | "share" | "comfort" | "sorry" | "insult" | "threat" | "thanks" | "flirt" | "date" | "pair" | "part" | "hug" | "come" | "stay" | "off" | "watch" | "live" | "bye" | "chat") "\"" | ("outing" | "meet") "\"" "," "\"want\":\"" ("none" | "medical" | "shop" | "guns" | "garage" | "house") "\"" "," "\"time\":\"" ("none" | "now" | "in_two" | "evening" | "morning") "\"" "," "\"role\":\"" ("none" | "search" | "cover") "\"") "}"'

function Ask-Model($question) {
    $lines = $question -split "`n"
    $body = @{ messages = @(); cache_prompt = $true; repeat_penalty = 1.08; top_p = 0.9; temperature = 0.7; max_tokens = 80 }
    if ($taught) { $body.lora = @(@{ id = 0; scale = 0.0 }) }
    $role, $part = '', @()
    foreach ($line in $lines) {
        if ($line -match '^tokens (\d+)$' -and -not $role) { $body.max_tokens = [int]$Matches[1] }
        elseif ($line -eq 'json 1' -and -not $role) {
            $body.temperature = 0
            $body.grammar = $grammar
            if ($taught) { $body.lora = @(@{ id = 0; scale = 1.0 }) }
        }
        elseif ($line -match '^---(system|user|assistant|end)$') {
            if ($role) { $body.messages += @{ role = $role; content = ($part -join "`n") } }
            $role, $part = $Matches[1], @()
        }
        elseif ($role) { $part += $line }
    }
    $json = $utf8.GetBytes(($body | ConvertTo-Json -Depth 12 -Compress))
    $r = Invoke-WebRequest "http://127.0.0.1:$Port/v1/chat/completions" -Method Post -Body $json -ContentType 'application/json; charset=utf-8' -UseBasicParsing -TimeoutSec 60
    $text = $utf8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json
    return $text.choices[0].message.content
}

# Whatever way this window is closed, the model must not stay behind: Windows ends it together with the program.
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class MindJob {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateJobObject(IntPtr a, string name);
    [DllImport("kernel32.dll")] static extern bool SetInformationJobObject(IntPtr job, int what, IntPtr info, uint size);
    [DllImport("kernel32.dll")] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    static IntPtr job;
    public static bool Hold(IntPtr process) {
        job = CreateJobObject(IntPtr.Zero, null);
        int size = IntPtr.Size == 8 ? 144 : 112;                // JOBOBJECT_EXTENDED_LIMIT_INFORMATION
        IntPtr info = Marshal.AllocHGlobal(size);
        for (int i = 0; i < size; i++) Marshal.WriteByte(info, i, 0);
        Marshal.WriteInt32(info, 16, 0x2000);                   // kill on close
        bool ok = SetInformationJobObject(job, 9, info, (uint)size) && AssignProcessToJobObject(job, process);
        Marshal.FreeHGlobal(info);
        return ok;
    }
}
'@

$server = $null
try {
    if (-not (Test-Path $Zomboid)) { throw "no folder $Zomboid - start the game once, or name the right folder: -Zomboid" }
    New-Item -ItemType Directory -Force $places[0] | Out-Null
    New-Item -ItemType Directory -Force $Data | Out-Null
    $exe = Join-Path $Data 'llama\llama-server.exe'
    $taught = -not $Model -and (Test-Path $Meaning)          # it fits no other model
    if (-not $Model) { $Model = Join-Path $Data $Weights.file }
    $needs = @()
    if (-not (Test-Path $exe)) { $needs += $Runner.mb }
    if (-not (Test-Path $Model)) { $needs += $Weights.mb }
    if ($needs.Count -and -not $Yes) {
        $sum = ($needs | Measure-Object -Sum).Sum
        Say "Нужно один раз скачать программу и модель, всего $sum МБ. Папка: $Data" "The runner and the model have to be downloaded once, $sum MB. Folder: $Data" 'White'
        if ((Read-Host $(if ($ru) { 'Скачать? (д/н)' } else { 'Download? (y/n)' })) -notmatch '^[yYдД]') { return }
    }
    if (-not (Test-Path $exe)) {
        $zip = Join-Path $Data 'llama.zip'
        Get-Part $Runner $zip
        Expand-Archive $zip (Join-Path $Data 'llama') -Force
        Remove-Item $zip
    }
    if (-not (Test-Path $Model)) { Get-Part $Weights $Model }

    $threads = [Math]::Max(2, [Math]::Min(8, [Environment]::ProcessorCount / 2 - 1))
    $a = @('-m', "`"$Model`"", '-c', '4096', '-np', '1', '--host', '127.0.0.1', '--port', $Port, '-t', [int]$threads, '--reasoning', 'off')
    if ($Cpu) { $a += @('-ngl', '0', '--device', 'none') } else { $a += @('-ngl', '99') }
    if ($taught) { $a += @('--lora', "`"$Meaning`"", '--lora-init-without-apply') }
    Say 'Запускаю модель. В первый раз это может занять минуту...' 'Starting the model. The first time it may take a minute...'
    $server = Start-Process $exe -ArgumentList $a -PassThru -WindowStyle Hidden -RedirectStandardError (Join-Path $Data 'server.log') -RedirectStandardOutput (Join-Path $Data 'server.out')
    [MindJob]::Hold($server.Handle) | Out-Null
    for ($i = 0; ; $i++) {
        if ($server.HasExited) { throw "the model did not start, see $Data\server.log" }
        try { Invoke-WebRequest "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 2 | Out-Null; break } catch { }
        if ($i -gt 240) { throw 'the model takes too long to start' }
        Start-Sleep -Milliseconds 500
    }
    # first questions nobody hears: the graphics card gets ready for the real ones, which may take a while once
    $long = 'You are a survivor in Kentucky, 1993. ' * 40
    Ask-Model "json 0`ntokens 12`n---system`n$long`n---user`nHi`n---end" | Out-Null
    Ask-Model "json 1`ntokens 50`n---system`n$long`n---user`nHow are you?`n---end" | Out-Null
    Say 'Готово. Можно играть, это окно не закрывай.' 'Ready. Go and play, and leave this window open.' 'Green'

    $done, $beat, $seen = '', [DateTime]::MinValue, $null
    while (-not $server.HasExited) {
        if (([DateTime]::Now - $beat).TotalSeconds -gt 2) {
            $beat = [DateTime]::Now
            Write-Everywhere 'alive' ([DateTimeOffset]::UtcNow.ToUnixTimeSeconds().ToString() + "`n")
        }
        $ask = Find-Question
        $question = if ($ask -and $ask.LastWriteTimeUtc -ne $seen) { Read-Question $ask.FullName } else { '' }
        if ($question -match '^id (\d+)\n' -and $question -match '---end\s*$') {
            $seen = $ask.LastWriteTimeUtc
            $id = ($question -split "`n")[0].Substring(3)
            if (-not $done -and ([DateTime]::UtcNow - $seen).TotalSeconds -gt 20) { $done = $id }      # from an earlier game
            if ($id -ne $done) {
                $done = $id
                $clock = [Diagnostics.Stopwatch]::StartNew()
                try { $words = Ask-Model $question } catch { $words = ''; Say "Ошибка: $_" "Error: $_" 'Yellow' }
                Write-Everywhere 'answer' "id $id`n$words`n---end`n"
                Write-Host ("{0:0.0} s  {1}" -f $clock.Elapsed.TotalSeconds, $words) -ForegroundColor DarkGray
            }
        }
        Start-Sleep -Milliseconds 40
    }
    throw 'the model has stopped'
} catch {
    Say "Не получилось: $_" "It did not work: $_" 'Red'
    if (-not $Yes) { Read-Host 'Enter' | Out-Null }
} finally {
    if ($server -and -not $server.HasExited) { Stop-Process -Id $server.Id -Force }
    foreach ($p in $places) { Remove-Item (Join-Path $p 'MJMind_alive.txt') -ErrorAction SilentlyContinue }
}
