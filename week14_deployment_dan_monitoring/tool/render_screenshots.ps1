# Render bukti teks (output terminal asli) menjadi PNG agar mudah dibaca.
# Tidak ada data yang dikarang: setiap PNG hanya merender isi file raw-*.txt.
Add-Type -AssemblyName System.Drawing

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir
$shots = Join-Path $root 'screenshots'

function Render-Transcript {
    param(
        [Parameter(Mandatory = $true)][string]$InputPath,
        [Parameter(Mandatory = $true)][string]$OutputPath,
        [Parameter(Mandatory = $true)][string]$Title,
        [int]$TailLines = 0,
        [string]$HeaderColor = '#2D2D30',
        [string]$TitleColor = '#4EC9B0'
    )

    $text = Get-Content -LiteralPath $InputPath -Raw -Encoding UTF8
    # Normalisasi glyph centang yang berubah karena perbedaan code page terminal.
    $text = $text.Replace([string][char]0xFFFD, 'OK').Replace('ΓêÜ', 'OK').Replace('âˆš', 'OK')
    $allLines = ($text -replace "`r", '') -split "`n"
    if ($TailLines -gt 0 -and $allLines.Count -gt $TailLines) {
        $allLines = @("... (ringkasan; output lengkap ada di $([System.IO.Path]::GetFileName($InputPath))) ...", '') + $allLines[($allLines.Count - $TailLines)..($allLines.Count - 1)]
    }

    $wrapped = New-Object System.Collections.Generic.List[string]
    foreach ($line in $allLines) {
        $line = $line -replace "`t", '    '
        if ($line.Length -eq 0) { $wrapped.Add(''); continue }
        $index = 0
        while ($index -lt $line.Length) {
            $take = [Math]::Min(118, $line.Length - $index)
            $wrapped.Add($line.Substring($index, $take))
            $index += $take
        }
    }

    $width = 1500
    $headerHeight = 58
    $padding = 24
    $lineHeight = 21
    $footerHeight = 30
    $height = $headerHeight + ($padding * 2) + ($wrapped.Count * $lineHeight) + $footerHeight
    if ($height -lt 220) { $height = 220 }
    if ($height -gt 6000) { $height = 6000 }

    $bitmap = New-Object System.Drawing.Bitmap($width, $height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#1E1E1E'))
    $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit

    $headerBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($HeaderColor))
    $graphics.FillRectangle($headerBrush, 0, 0, $width, $headerHeight)

    $titleFont = New-Object System.Drawing.Font('Segoe UI', 17, [System.Drawing.FontStyle]::Bold)
    $titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($TitleColor))
    $graphics.DrawString($Title, $titleFont, $titleBrush, 20, 15)

    $bodyFont = New-Object System.Drawing.Font('Consolas', 14)
    $bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#D4D4D4'))
    $accentBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#569CD6'))
    $y = $headerHeight + $padding
    foreach ($line in $wrapped) {
        $brush = $bodyBrush
        if ($line -match '^(===|---|>)' -or $line -match '^(All tests passed|No issues found|Formatted|Got dependencies|Built|EXIT=|FORMAT_EXIT)') {
            $brush = $accentBrush
        }
        $graphics.DrawString($line, $bodyFont, $brush, $padding, $y)
        $y += $lineHeight
    }

    $footerFont = New-Object System.Drawing.Font('Segoe UI', 9)
    $footerBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#808080'))
    $footer = "Sumber: $([System.IO.Path]::GetFileName($InputPath)) - dirender dari output asli"
    $graphics.DrawString($footer, $footerFont, $footerBrush, $padding, ($height - 24))

    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bitmap.Dispose()
    Write-Output "OK -> $([System.IO.Path]::GetFileName($OutputPath))"
}

Render-Transcript -InputPath (Join-Path $shots 'raw-00-environment.txt') -OutputPath (Join-Path $shots '01-environment.png') -Title '1. Lingkungan, branch, dan commit kandidat' -TailLines 40
Render-Transcript -InputPath (Join-Path $shots 'raw-01-pub-get.txt') -OutputPath (Join-Path $shots '02-pub-get.png') -Title '2a. flutter pub get' -TailLines 8
Render-Transcript -InputPath (Join-Path $shots 'raw-02-format-check.txt') -OutputPath (Join-Path $shots '03-format-check.png') -Title '2b. dart format --set-exit-if-changed .' -TailLines 5
Render-Transcript -InputPath (Join-Path $shots 'raw-03-analyze.txt') -OutputPath (Join-Path $shots '04-analyze.png') -Title '2c. flutter analyze --fatal-infos' -TailLines 8
Render-Transcript -InputPath (Join-Path $shots 'raw-04-test.txt') -OutputPath (Join-Path $shots '05-flutter-test.png') -Title '2d. flutter test (40 test)' -TailLines 16
Render-Transcript -InputPath (Join-Path $shots 'raw-build-appbundle-clean.txt') -OutputPath (Join-Path $shots '06-build-appbundle.png') -Title '2e. flutter build appbundle --release' -TailLines 12
Render-Transcript -InputPath (Join-Path $shots 'raw-06-artifact-info.txt') -OutputPath (Join-Path $shots '07-artifact-info.png') -Title '2f. Versi, path, ukuran, dan SHA-256 artefak'
Render-Transcript -InputPath (Join-Path $shots 'raw-07-secret-audit.txt') -OutputPath (Join-Path $shots '08-secret-audit.png') -Title '2g. Audit secret dan file sensitif'
Render-Transcript -InputPath (Join-Path $shots 'raw-08-sanitize-demo.txt') -OutputPath (Join-Path $shots '09-log-sanitizer.png') -Title '3a. Demonstrasi penyamaran log untuk AI'
Render-Transcript -InputPath (Join-Path $shots 'raw-09-telemetry-tests.txt') -OutputPath (Join-Path $shots '11-telemetry-tests.png') -Title '3b. Test telemetry: event, non-fatal, sanitasi' -TailLines 18
Render-Transcript -InputPath (Join-Path $shots 'raw-build-apk-clean.txt') -OutputPath (Join-Path $shots '12-build-apk.png') -Title '2h. flutter build apk --release (alternatif distribusi)' -TailLines 10
Render-Transcript -InputPath (Join-Path $shots 'raw-13-git-state.txt') -OutputPath (Join-Path $shots '13-git-state.png') -Title '4. Status Git: main, belum commit, belum push'
Render-Transcript -InputPath (Join-Path $shots 'raw-17-device-test.txt') -OutputPath (Join-Path $shots '17-device-test.png') -Title '6. Uji perangkat fisik: info device, langkah, temuan P0'
Render-Transcript -InputPath (Join-Path $shots 'raw-14-dashboard-limitation.txt') -OutputPath (Join-Path $shots '14-dashboard-limitation.png') -Title 'BATASAN: dashboard Firebase tidak dapat diverifikasi' -HeaderColor '#5A3E00' -TitleColor '#FFD166'
Render-Transcript -InputPath (Join-Path $shots 'raw-15-distribution-limitation.txt') -OutputPath (Join-Path $shots '15-distribution-limitation.png') -Title 'Status distribusi & uji perangkat (jujur)' -HeaderColor '#1E4D3A' -TitleColor '#7FE0B0'
Render-Transcript -InputPath (Join-Path $shots 'raw-16-final-checks.txt') -OutputPath (Join-Path $shots '16-final-checks.png') -Title '5. Pemeriksaan akhir: format, analyze, test, git status'

