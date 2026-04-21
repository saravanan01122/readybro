# PowerShell script to remove print and debugPrint statements from Dart files
# in the ReadyBro monorepo

$rootPath = "d:\Meena-AI\RBNET\readybro"
$apps = @("rbnet", "engineerbro", "adminbro")
$totalRemoved = 0

Write-Host "Removing print() and debugPrint() statements from Dart files..." -ForegroundColor Yellow
Write-Host "=" * 70

foreach ($app in $apps) {
    $libPath = Join-Path $rootPath "$app\lib"
    
    if (-not (Test-Path $libPath)) {
        Write-Host "Warning: $libPath does not exist" -ForegroundColor Red
        continue
    }
    
    Write-Host "`nProcessing $app..." -ForegroundColor Cyan
    
    $dartFiles = Get-ChildItem -Path $libPath -Filter "*.dart" -Recurse
    $appRemoved = 0
    $filesModified = @()
    
    foreach ($file in $dartFiles) {
        $content = Get-Content $file.FullName -Raw -Encoding UTF8
        $originalContent = $content
        $fileRemoved = 0
        
        # Remove single-line print statements
        $content = $content -replace '^\s*(print|debugPrint)\s*\([^;]*\);\s*\r?\n', ''
        
        # Remove multi-line print statements (more complex pattern)
        # This pattern looks for print( at line start and continues until ); is found
        $lines = $content -split '\r?\n'
        $newLines = @()
        $skipLines = $false
        $parenCount = 0
        
        for ($i = 0; $i -lt $lines.Length; $i++) {
            $line = $lines[$i]
            
            # Check if this line starts a print statement
            if ($line -match '^\s*(print|debugPrint)\s*\(') {
                $parenCount = 0
                
                # Count parentheses in the line
                foreach ($char in $line.ToCharArray()) {
                    if ($char -eq '(') { $parenCount++ }
                    elseif ($char -eq ')') { $parenCount-- }
                }
                
                # If statement completes on this line
                if ($parenCount -eq 0 -and $line -match '.*\);.*') {
                    # Skip this line (it's a complete print statement)
                    $fileRemoved++
                    continue
                }
                
                # Multi-line print statement starts
                $skipLines = $true
                continue
            }
            
            # If we're in the middle of a multi-line print statement
            if ($skipLines) {
                # Count parentheses
                foreach ($char in $line.ToCharArray()) {
                    if ($char -eq '(') { $parenCount++ }
                    elseif ($char -eq ')') { $parenCount-- }
                }
                
                # Check if statement ends
                if ($parenCount -eq 0 -and $line -match '.*\);.*') {
                    $skipLines = $false
                    $fileRemoved++
                    continue
                }
                
                # Still in multi-line statement, skip this line
                continue
            }
            
            # Regular line, keep it
            $newLines += $line
        }
        
        # Rejoin lines and compare
        $newContent = $newLines -join "`r`n"
        if ($newContent -ne $originalContent) {
            # Write the modified content back
            $newContent | Set-Content -Path $file.FullName -Encoding UTF8 -NoNewline
            $filesModified += @{Path = $file.FullName; Count = $fileRemoved}
            $appRemoved += $fileRemoved
        }
    }
    
    Write-Host "  Processed $($dartFiles.Count) .dart files" -ForegroundColor White
    Write-Host "  Total statements removed: $appRemoved" -ForegroundColor Green
    
    if ($filesModified.Count -gt 0) {
        Write-Host "  Files modified:" -ForegroundColor White
        foreach ($fileInfo in $filesModified) {
            $relPath = $fileInfo.Path.Replace("${rootPath}\", "")
            Write-Host "    ${relPath}: $($fileInfo.Count) statement(s)" -ForegroundColor Gray
        }
    } else {
        Write-Host "  No print statements found" -ForegroundColor Gray
    }
    
    $totalRemoved += $appRemoved
}

Write-Host "`n" + ("=" * 70)
Write-Host "SUMMARY: $totalRemoved print/debugPrint statements removed across all apps" -ForegroundColor Green

if ($totalRemoved -gt 0) {
    Write-Host "`n✓ All print statements have been successfully removed!" -ForegroundColor Green
    Write-Host "  Remember to test the apps to ensure functionality is not affected." -ForegroundColor Yellow
} else {
    Write-Host "`n✓ No print statements found - apps are already clean!" -ForegroundColor Green
}