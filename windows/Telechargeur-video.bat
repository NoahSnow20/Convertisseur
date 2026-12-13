<# : Telechargeur video (Windows) - double-clique sur ce fichier
@echo off
set "TV_SCRIPT=%~f0"
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "iex ([IO.File]::ReadAllText($env:TV_SCRIPT, [Text.Encoding]::UTF8))"
exit /b
#>

# ---------------------------------------------------------------
#  Téléchargeur vidéo : colle un lien, choisis le format, télécharge.
#  Utilise les outils libres yt-dlp, FFmpeg et Deno, installés
#  automatiquement dans %LOCALAPPDATA%\TelechargeurVideo au premier lancement.
# ---------------------------------------------------------------
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Tools = Join-Path $env:LOCALAPPDATA 'TelechargeurVideo'
$Ytdlp = Join-Path $Tools 'yt-dlp.exe'
$Ffmpeg = Join-Path $Tools 'ffmpeg.exe'
$Deno = Join-Path $Tools 'deno.exe'
$CfgFile = Join-Path $Tools 'reglages.txt'
New-Item -ItemType Directory -Force -Path $Tools | Out-Null

# ---------- couleurs ----------
$Yellow = [Drawing.Color]::FromArgb(255, 216, 74)
$Ink = [Drawing.Color]::FromArgb(21, 25, 31)
$Coral = [Drawing.Color]::FromArgb(255, 90, 78)
$Card = [Drawing.Color]::FromArgb(245, 247, 250)
$FontBig = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Bold)
$Font = New-Object Drawing.Font('Segoe UI', 11)
$FontB = New-Object Drawing.Font('Segoe UI', 11, [Drawing.FontStyle]::Bold)

# ---------- fenêtre ----------
$form = New-Object Windows.Forms.Form
$form.Text = 'Téléchargeur vidéo'
$form.ClientSize = New-Object Drawing.Size(640, 640)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [Drawing.Color]::White
$form.Font = $Font
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false

$head = New-Object Windows.Forms.Panel
$head.BackColor = $Yellow; $head.Dock = 'Top'; $head.Height = 84
$form.Controls.Add($head)
$t = New-Object Windows.Forms.Label
$t.Text = 'Téléchargeur vidéo'; $t.Font = $FontBig; $t.ForeColor = $Ink
$t.AutoSize = $true; $t.Location = New-Object Drawing.Point(20, 10)
$head.Controls.Add($t)
$st = New-Object Windows.Forms.Label
$st.Text = 'Colle un lien, choisis le format, et c''est parti.'
$st.ForeColor = $Ink; $st.AutoSize = $true; $st.Location = New-Object Drawing.Point(23, 52)
$head.Controls.Add($st)

function Add-Label($text, $y) {
  $l = New-Object Windows.Forms.Label
  $l.Text = $text; $l.Font = $FontB; $l.AutoSize = $true
  $l.Location = New-Object Drawing.Point(20, $y)
  $form.Controls.Add($l); $l
}
function Add-Button($text, $x, $y, $w, $h, $primary) {
  $b = New-Object Windows.Forms.Button
  $b.Text = $text; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, $h)
  $b.FlatStyle = 'Flat'; $b.Cursor = [Windows.Forms.Cursors]::Hand
  if ($primary) { $b.BackColor = $Coral; $b.ForeColor = [Drawing.Color]::White; $b.FlatAppearance.BorderSize = 0; $b.Font = $FontB }
  else { $b.BackColor = [Drawing.Color]::White; $b.FlatAppearance.BorderColor = $Ink }
  $form.Controls.Add($b); $b
}

Add-Label '1. Lien de la vidéo' 100 | Out-Null
$url = New-Object Windows.Forms.TextBox
$url.Location = New-Object Drawing.Point(20, 128); $url.Size = New-Object Drawing.Size(480, 30)
$form.Controls.Add($url)
$paste = Add-Button 'Coller' 510 126 110 32 $false

Add-Label '2. Format' 172 | Out-Null
$fmt = New-Object Windows.Forms.ComboBox
$fmt.DropDownStyle = 'DropDownList'
$fmt.Location = New-Object Drawing.Point(20, 200); $fmt.Size = New-Object Drawing.Size(290, 30)
$Formats = [ordered]@{
  'MP4 (vidéo, marche partout)' = 'mp4'; 'WEBM (vidéo)' = 'webm'; 'MKV (vidéo)' = 'mkv'; 'MOV (vidéo, Apple)' = 'mov'
  'MP3 (son seulement)' = 'mp3'; 'M4A (son)' = 'm4a'; 'WAV (son, sans perte)' = 'wav'; 'FLAC (son, sans perte)' = 'flac'; 'OPUS (son)' = 'opus'
}
$Formats.Keys | ForEach-Object { [void]$fmt.Items.Add($_) }
$fmt.SelectedIndex = 0
$form.Controls.Add($fmt)

$qual = New-Object Windows.Forms.ComboBox
$qual.DropDownStyle = 'DropDownList'
$qual.Location = New-Object Drawing.Point(330, 200); $qual.Size = New-Object Drawing.Size(290, 30)
$form.Controls.Add($qual)
$VideoQ = [ordered]@{ 'Meilleure qualité' = 0; '4K (2160p)' = 2160; '1440p' = 1440; '1080p (Full HD)' = 1080; '720p (HD)' = 720; '480p' = 480; '360p (petit fichier)' = 360 }
$AudioQ = [ordered]@{ 'Meilleure qualité' = '0'; '320 kbit/s' = '320K'; '192 kbit/s' = '192K'; '128 kbit/s (petit fichier)' = '128K' }
function Fill-Quality {
  $qual.Items.Clear()
  $isAudio = @('mp3','m4a','wav','flac','opus') -contains $Formats[$fmt.SelectedItem]
  $src = if ($isAudio) { $AudioQ } else { $VideoQ }
  $src.Keys | ForEach-Object { [void]$qual.Items.Add($_) }
  $qual.SelectedIndex = 0
  $qual.Enabled = -not (@('wav','flac') -contains $Formats[$fmt.SelectedItem])
}
$fmt.Add_SelectedIndexChanged({ Fill-Quality })
Fill-Quality

Add-Label '3. Dossier où enregistrer' 244 | Out-Null
$folder = New-Object Windows.Forms.TextBox
$folder.Location = New-Object Drawing.Point(20, 272); $folder.Size = New-Object Drawing.Size(480, 30); $folder.ReadOnly = $true
$folder.Text = Join-Path $env:USERPROFILE 'Downloads'
if (Test-Path $CfgFile) { $saved = (Get-Content -LiteralPath $CfgFile -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -First 1); if ($saved -and (Test-Path -LiteralPath $saved)) { $folder.Text = $saved } }
$form.Controls.Add($folder)
$browse = Add-Button 'Changer…' 510 270 110 32 $false

$playlist = New-Object Windows.Forms.CheckBox
$playlist.Text = 'Si c''est une playlist, tout télécharger'
$playlist.AutoSize = $true; $playlist.Location = New-Object Drawing.Point(20, 314)
$form.Controls.Add($playlist)

$go = Add-Button 'Télécharger' 20 350 300 50 $true
$go.Font = New-Object Drawing.Font('Segoe UI', 14, [Drawing.FontStyle]::Bold)
$stop = Add-Button 'Arrêter' 330 350 140 50 $false; $stop.Enabled = $false
$open = Add-Button 'Ouvrir le dossier' 480 350 140 50 $false

$bar = New-Object Windows.Forms.ProgressBar
$bar.Location = New-Object Drawing.Point(20, 414); $bar.Size = New-Object Drawing.Size(600, 18); $bar.Maximum = 1000
$form.Controls.Add($bar)
$status = New-Object Windows.Forms.Label
$status.Location = New-Object Drawing.Point(20, 438); $status.Size = New-Object Drawing.Size(600, 24); $status.Font = $FontB
$form.Controls.Add($status)

$log = New-Object Windows.Forms.TextBox
$log.Multiline = $true; $log.ReadOnly = $true; $log.ScrollBars = 'Vertical'
$log.Location = New-Object Drawing.Point(20, 466); $log.Size = New-Object Drawing.Size(600, 120)
$log.BackColor = $Card; $log.Font = New-Object Drawing.Font('Consolas', 9)
$form.Controls.Add($log)

$note = New-Object Windows.Forms.Label
$note.Text = 'Télécharge seulement des vidéos que tu as le droit de garder : les tiennes, libres de droits, ou autorisées par le site.'
$note.Location = New-Object Drawing.Point(20, 594); $note.Size = New-Object Drawing.Size(600, 40)
$note.ForeColor = [Drawing.Color]::FromArgb(79, 90, 102); $note.Font = New-Object Drawing.Font('Segoe UI', 9)
$form.Controls.Add($note)

function Log($s) { $log.AppendText($s + "`r`n") }
function Set-Status($s) { $status.Text = $s }

# ---------- boutons simples ----------
$paste.Add_Click({ $c = [Windows.Forms.Clipboard]::GetText(); if ($c) { $url.Text = $c.Trim() } })
$browse.Add_Click({
  $d = New-Object Windows.Forms.FolderBrowserDialog
  $d.Description = 'Où enregistrer les vidéos ?'; $d.SelectedPath = $folder.Text
  if ($d.ShowDialog() -eq 'OK') { $folder.Text = $d.SelectedPath; Set-Content -LiteralPath $CfgFile -Value $d.SelectedPath -Encoding UTF8 }
})
$open.Add_Click({ Start-Process explorer.exe -ArgumentList ('"' + $folder.Text + '"') })
$form.Add_Shown({
  $c = [Windows.Forms.Clipboard]::GetText()
  if ($c -match '^\s*https?://') { $url.Text = $c.Trim() }
  Ensure-Tools
})

# ---------- installation des outils (première fois) ----------
$script:setupJob = $null
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 200

function Ensure-Tools {
  if ((Test-Path $Ytdlp) -and (Test-Path $Ffmpeg) -and (Test-Path $Deno)) {
    Set-Status 'Prêt. Colle un lien et clique sur Télécharger.'
    # mise à jour silencieuse de yt-dlp (les sites changent souvent)
    try { Start-Process -FilePath $Ytdlp -ArgumentList '-U' -WindowStyle Hidden } catch {}
    return
  }
  $go.Enabled = $false
  Set-Status 'Première utilisation : installation des outils (1 à 3 minutes)…'
  $bar.Style = 'Marquee'
  Log 'Téléchargement de yt-dlp, FFmpeg et Deno depuis GitHub…'
  $script:setupJob = Start-Job -ArgumentList $Tools -ScriptBlock {
    param($Tools)
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $y = Join-Path $Tools 'yt-dlp.exe'
    if (-not (Test-Path $y)) { Invoke-WebRequest -UseBasicParsing 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' -OutFile "$y.part"; Move-Item -Force "$y.part" $y }
    $f = Join-Path $Tools 'ffmpeg.exe'
    if (-not (Test-Path $f)) {
      $z = Join-Path $Tools 'ffmpeg.zip'
      Invoke-WebRequest -UseBasicParsing 'https://github.com/yt-dlp/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip' -OutFile $z
      $x = Join-Path $Tools 'ffmpeg-tmp'
      if (Test-Path $x) { Remove-Item -Recurse -Force $x }
      Expand-Archive -LiteralPath $z -DestinationPath $x -Force
      Get-ChildItem -Path $x -Recurse -Include 'ffmpeg.exe','ffprobe.exe' | ForEach-Object { Copy-Item -Force $_.FullName $Tools }
      Remove-Item -Recurse -Force $x; Remove-Item -Force $z
    }
    $d = Join-Path $Tools 'deno.exe'
    if (-not (Test-Path $d)) {
      $z = Join-Path $Tools 'deno.zip'
      Invoke-WebRequest -UseBasicParsing 'https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip' -OutFile $z
      Expand-Archive -LiteralPath $z -DestinationPath $Tools -Force
      Remove-Item -Force $z
    }
    'ok'
  }
  $timer.Start()
}

# ---------- téléchargement ----------
$script:proc = $null
$script:outTask = $null
$script:errTask = $null
$script:lastFile = $null

function Start-Download {
  $u = $url.Text.Trim() -replace '"', ''
  if ($u -notmatch '^https?://') { [Windows.Forms.MessageBox]::Show('Colle d''abord un lien qui commence par https://', 'Lien manquant') | Out-Null; return }
  $f = $Formats[$fmt.SelectedItem]
  $isAudio = @('mp3','m4a','wav','flac','opus') -contains $f
  $out = Join-Path $folder.Text '%(title)s.%(ext)s'
  $a = New-Object Collections.Generic.List[string]
  $a.AddRange([string[]]@('--newline', '--encoding', 'utf-8', '--ffmpeg-location', $Tools, '--windows-filenames', '-o', $out))
  if (-not $playlist.Checked) { $a.Add('--no-playlist') }
  if ($isAudio) {
    $a.AddRange([string[]]@('-f', 'ba/b', '-x', '--audio-format', $f))
    if ($qual.Enabled) { $a.AddRange([string[]]@('--audio-quality', [string]$AudioQ[$qual.SelectedItem])) }
  } else {
    $h = $VideoQ[$qual.SelectedItem]
    $sort = @()
    if ($h -gt 0) { $sort += "res:$h" }
    switch ($f) {
      'mp4'  { $sort += 'vcodec:h264', 'ext:mp4:m4a'; $a.AddRange([string[]]@('--merge-output-format', 'mp4', '--remux-video', 'mp4')) }
      'mov'  { $sort += 'vcodec:h264', 'ext:mp4:m4a'; $a.AddRange([string[]]@('--merge-output-format', 'mp4', '--remux-video', 'mov')) }
      'webm' { $sort += 'ext:webm:webm'; $a.AddRange([string[]]@('--merge-output-format', 'webm', '--remux-video', 'webm')) }
      'mkv'  { $a.AddRange([string[]]@('--merge-output-format', 'mkv', '--remux-video', 'mkv')) }
    }
    $a.AddRange([string[]]@('-f', 'bv*+ba/b'))
    if ($sort.Count) { $a.AddRange([string[]]@('-S', ($sort -join ','))) }
  }
  $a.Add('--')
  $a.Add($u)

  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $Ytdlp
  $psi.Arguments = ($a | ForEach-Object { if ($_ -match '[\s"]' -or $_ -eq '') { '"' + ($_ -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"' } else { $_ } }) -join ' '
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
  $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
  $psi.EnvironmentVariables['PATH'] = $Tools + ';' + $env:PATH
  $psi.EnvironmentVariables['PYTHONIOENCODING'] = 'utf-8'

  $log.Clear(); $bar.Style = 'Continuous'; $bar.Value = 0
  Set-Status 'Connexion…'
  $script:lastFile = $null
  $script:proc = [Diagnostics.Process]::Start($psi)
  $script:outTask = $script:proc.StandardOutput.ReadLineAsync()
  $script:errTask = $script:proc.StandardError.ReadLineAsync()
  $go.Enabled = $false; $stop.Enabled = $true
  $timer.Start()
}

function Handle-Line($line) {
  if ($null -eq $line) { return }
  if ($line -match '^\[download\]\s+([\d.]+)%') {
    $p = [double]$Matches[1]
    $bar.Value = [Math]::Min(1000, [int]($p * 10))
    $rest = ($line -replace '^\[download\]\s+', '')
    Set-Status ('Téléchargement : ' + $rest)
    return
  }
  if ($line -match 'Destination:\s+(.+)$') { $script:lastFile = $Matches[1] }
  if ($line -match 'Merging formats into "(.+)"') { $script:lastFile = $Matches[1]; Set-Status 'Assemblage de l''image et du son…' }
  if ($line -match '^\[ExtractAudio\]') { Set-Status 'Conversion du son…' }
  if ($line -match '^\[VideoRemuxer\]') { Set-Status 'Mise au bon format…' }
  Log $line
}

function Pump {
  # installation en cours ?
  if ($script:setupJob) {
    if ($script:setupJob.State -eq 'Running') { return }
    $bar.Style = 'Continuous'
    if ($script:setupJob.State -eq 'Completed' -and (Test-Path $Ytdlp) -and (Test-Path $Ffmpeg)) {
      Log 'Outils installés.'; Set-Status 'Prêt. Colle un lien et clique sur Télécharger.'
    } else {
      $err = ($script:setupJob.ChildJobs | ForEach-Object { $_.JobStateInfo.Reason.Message }) -join ' '
      Log ('Erreur d''installation : ' + $err)
      Set-Status 'Installation impossible. Vérifie ta connexion internet puis relance.'
    }
    Remove-Job -Force $script:setupJob; $script:setupJob = $null
    $go.Enabled = $true
    $timer.Stop()
    return
  }
  if (-not $script:proc) { $timer.Stop(); return }
  $n = 0
  while ($script:outTask -and $script:outTask.IsCompleted -and $n -lt 200) {
    $l = $script:outTask.Result
    if ($null -eq $l) { $script:outTask = $null; break }
    Handle-Line $l; $script:outTask = $script:proc.StandardOutput.ReadLineAsync(); $n++
  }
  while ($script:errTask -and $script:errTask.IsCompleted -and $n -lt 400) {
    $l = $script:errTask.Result
    if ($null -eq $l) { $script:errTask = $null; break }
    Handle-Line $l; $script:errTask = $script:proc.StandardError.ReadLineAsync(); $n++
  }
  if ($script:proc.HasExited -and -not $script:outTask -and -not $script:errTask) {
    $code = $script:proc.ExitCode
    $script:proc = $null; $timer.Stop()
    $go.Enabled = $true; $stop.Enabled = $false
    if ($code -eq 0) {
      $bar.Value = 1000
      Set-Status 'C''est prêt ! La vidéo est dans ton dossier.'
      [System.Media.SystemSounds]::Asterisk.Play()
    } else {
      Set-Status 'Échec. Regarde le détail ci-dessous (lien privé, supprimé, ou site non pris en charge ?).'
    }
  }
}
$timer.Add_Tick({ try { Pump } catch { Log ('Erreur : ' + $_.Exception.Message) } })

$go.Add_Click({ try { Start-Download } catch { Log ('Erreur : ' + $_.Exception.Message); $go.Enabled = $true } })
$url.Add_KeyDown({ if ($_.KeyCode -eq 'Enter' -and $go.Enabled) { $go.PerformClick() } })
$stop.Add_Click({
  if ($script:proc -and -not $script:proc.HasExited) {
    try { & taskkill.exe /T /F /PID $script:proc.Id | Out-Null } catch {}
    Set-Status 'Arrêté.'
  }
})
$form.Add_FormClosing({ if ($script:proc -and -not $script:proc.HasExited) { try { & taskkill.exe /T /F /PID $script:proc.Id | Out-Null } catch {} } })

[void]$form.ShowDialog()
