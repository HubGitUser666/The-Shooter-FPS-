# ExeForge Windows build window
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$workDir = $PSScriptRoot
$logPath = Join-Path $workDir 'build.log'
$dist = Join-Path $workDir 'dist'
$started = (Get-Date).AddSeconds(-2)
$needPortable = $true
$needSetup = $true
$state = @{ Finished = $false }

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Building Your EXE'
$form.Size = New-Object System.Drawing.Size(580, 430)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.BackColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Building Your EXE'
$title.Font = New-Object System.Drawing.Font('Segoe UI', 18, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(30, 20)
$title.Size = New-Object System.Drawing.Size(520, 34)
$form.Controls.Add($title)

$status = New-Object System.Windows.Forms.Label
$status.Text = 'BUILD IN PROGRESS - PLEASE WAIT'
$status.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$status.Location = New-Object System.Drawing.Point(30, 75)
$status.Size = New-Object System.Drawing.Size(520, 25)
$form.Controls.Add($status)

$bar = New-Object System.Windows.Forms.ProgressBar
$bar.Location = New-Object System.Drawing.Point(30, 110)
$bar.Size = New-Object System.Drawing.Size(500, 26)
$bar.Style = 'Marquee'
$bar.MarqueeAnimationSpeed = 30
$form.Controls.Add($bar)

$result = New-Object System.Windows.Forms.Label
$result.Text = "Your applications are being generated. This process may take up to 10 minutes.`r`n`r`nPlease keep this window open until the build completes."
$result.Location = New-Object System.Drawing.Point(30, 155)
$result.Size = New-Object System.Drawing.Size(500, 100)
$form.Controls.Add($result)

$logBox = New-Object System.Windows.Forms.TextBox
$logBox.Multiline = $true
$logBox.ScrollBars = 'Both'
$logBox.ReadOnly = $true
$logBox.WordWrap = $false
$logBox.Font = New-Object System.Drawing.Font('Consolas', 9)
$logBox.Location = New-Object System.Drawing.Point(30, 235)
$logBox.Size = New-Object System.Drawing.Size(500, 75)
$logBox.Visible = $false
$form.Controls.Add($logBox)

$openBtn = New-Object System.Windows.Forms.Button
$openBtn.Text = 'OPEN DIST FOLDER'
$openBtn.Location = New-Object System.Drawing.Point(30, 330)
$openBtn.Size = New-Object System.Drawing.Size(240, 42)
$openBtn.Visible = $false
$openBtn.Add_Click({ if (Test-Path $dist) { Start-Process explorer.exe -ArgumentList $dist } })
$form.Controls.Add($openBtn)

$finishBtn = New-Object System.Windows.Forms.Button
$finishBtn.Text = 'FINISH'
$finishBtn.Location = New-Object System.Drawing.Point(290, 330)
$finishBtn.Size = New-Object System.Drawing.Size(240, 42)
$finishBtn.Visible = $false
$finishBtn.Add_Click({ $form.Close() })
$form.Controls.Add($finishBtn)

$viewLogBtn = New-Object System.Windows.Forms.Button
$viewLogBtn.Text = 'VIEW BUILD LOG'
$viewLogBtn.Location = New-Object System.Drawing.Point(30, 330)
$viewLogBtn.Size = New-Object System.Drawing.Size(240, 42)
$viewLogBtn.Visible = $false
$viewLogBtn.Add_Click({
    if (Test-Path $logPath) { $logBox.Text = Get-Content -LiteralPath $logPath -Raw }
    $logBox.Visible = $true
})
$form.Controls.Add($viewLogBtn)

# Closing the window cannot interrupt a running build.
$form.Add_FormClosing({ param($sender, $e)
    if (-not $state.Finished) {
        $e.Cancel = $true
        $result.Text = 'The build is still running. Please wait until it finishes.'
    } else {
        try { Remove-Item -LiteralPath (Join-Path $workDir '.exeforge-build.lock') -Force -ErrorAction SilentlyContinue } catch {}
    }
})

$proc = $null
$startError = $null
if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
    $startError = 'Node.js and npm were not found. Install Node.js, then try again.'
} elseif (-not $needPortable -and -not $needSetup) {
    $startError = 'Select at least one build target when generating the project.'
} else {
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = 'cmd.exe'
        $psi.Arguments = '/d /c call npm install > build.log 2>&1 && call npm run build >> build.log 2>&1'
        $psi.WorkingDirectory = $workDir
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.WindowStyle = 'Hidden'
        $proc = [System.Diagnostics.Process]::Start($psi)
    } catch { $startError = 'Could not start the build: ' + $_.Exception.Message }
}

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 500
$timer.Add_Tick({
    if (-not $startError -and -not $proc.HasExited) { return }
    $timer.Stop()
    $state.Finished = $true
    $bar.Style = 'Continuous'
    $ok = $false
    if (-not $startError -and $proc.ExitCode -eq 0) {
        # Only top-level, freshly written release artifacts count; win-unpacked
        # executables and an old successful build must not produce a false success.
        $files = @(Get-ChildItem -LiteralPath $dist -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $started -and $_.Length -gt 0 })
        $portable = @($files | Where-Object { $_.Name -match '-Portable\.exe$' }).Count -gt 0
        $setup = @($files | Where-Object { $_.Name -match '-Setup\.exe$' }).Count -gt 0
        $ok = ((-not $needPortable -or $portable) -and (-not $needSetup -or $setup))
    }
    if ($ok) {
        $bar.Value = 100
        $status.Text = 'BUILD COMPLETED SUCCESSFULLY!'
        $status.ForeColor = [System.Drawing.Color]::FromArgb(22, 163, 74)
        if ($needPortable -and $needSetup) {
            $result.Text = "Your Portable EXE and Windows Setup applications are ready.`r`n`r`nPlease open the dist folder to find your generated applications."
        } else {
            $result.Text = 'Your selected application is ready. Please open the dist folder to find it.'
        }
        $openBtn.Visible = $true
    } else {
        $status.Text = 'BUILD FAILED'
        $status.ForeColor = [System.Drawing.Color]::FromArgb(220, 38, 38)
        if ($startError) { $result.Text = $startError } else { $result.Text = 'The build failed or a selected output was not found. Review the build log for details.' }
        $viewLogBtn.Visible = $true
    }
    $finishBtn.Visible = $true
})
$timer.Start()
$form.ShowDialog() | Out-Null
$timer.Dispose()
if ($proc) { $proc.Dispose() }
