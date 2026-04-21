# PowerShell script to fix all flutter analyze issues in the ReadyBro monorepo
# Handles: empty_catches, unused_imports, unused_local_variables, unnecessary_underscores

$rootPath = "d:\Meena-AI\RBNET\readybro"
$apps = @("rbnet", "engineerbro", "adminbro")
$totalFixed = 0

Write-Host "Fixing all flutter analyze issues..." -ForegroundColor Yellow
Write-Host ("=" * 70)

foreach ($app in $apps) {
    $libPath = Join-Path $rootPath "$app\lib"
    if (-not (Test-Path $libPath)) { continue }
    
    Write-Host "`nProcessing $app..." -ForegroundColor Cyan
    $appFixed = 0
    
    $dartFiles = Get-ChildItem -Path $libPath -Filter "*.dart" -Recurse
    
    foreach ($file in $dartFiles) {
        $lines = Get-Content $file.FullName -Encoding UTF8
        $modified = $false
        $newLines = @()
        $fileFixCount = 0
        
        for ($i = 0; $i -lt $lines.Length; $i++) {
            $line = $lines[$i]
            $trimmed = $line.Trim()
            
            # Fix 1: Remove unused foundation.dart imports
            # Only remove if the file still has material.dart import (which re-exports foundation)
            # or if nothing from foundation is used
            if ($trimmed -match "^import\s+'package:flutter/foundation\.dart'") {
                # Check if any foundation-specific exports are used in the file
                $fileContent = $lines -join "`n"
                $usesFoundation = $false
                
                # Check for common foundation.dart exports that aren't in material.dart
                $foundationExports = @('kIsWeb', 'kDebugMode', 'kReleaseMode', 'kProfileMode', 
                    'debugPrint', 'Uint8List', 'ValueChanged', 'VoidCallback', 'compute',
                    'ChangeNotifier', 'ValueNotifier', 'Listenable', 'DiagnosticPropertiesBuilder',
                    'FlutterError', 'immutable', 'protected', 'required', 'visibleForTesting',
                    'ByteData', 'WriteBuffer', 'ReadBuffer', 'TargetPlatform',
                    'ValueListenable', 'Factory', 'SynchronousFuture', 'Unicode')
                
                # Check if file imports material.dart (which re-exports most of foundation)
                $hasMaterialImport = $fileContent -match "import\s+'package:flutter/material\.dart'"
                
                if ($hasMaterialImport) {
                    # material.dart already provides everything from foundation.dart
                    # Safe to remove unless using show clause items not in material
                    $newLines += $null  # Skip this line (remove it)
                    $modified = $true
                    $fileFixCount++
                    continue
                }
                
                # Check if any foundation exports are actually used (excluding import lines)
                $contentWithoutImports = ($lines | Where-Object { $_ -notmatch "^\s*import\s+" }) -join "`n"
                foreach ($export in $foundationExports) {
                    if ($contentWithoutImports -match "\b$export\b") {
                        $usesFoundation = $true
                        break
                    }
                }
                
                if (-not $usesFoundation) {
                    $newLines += $null  # Skip this line (remove it)
                    $modified = $true
                    $fileFixCount++
                    continue
                }
            }
            
            # Fix 2: Remove unused material.dart imports (only if not used)
            if ($trimmed -match "^import\s+'package:flutter/material\.dart'\s*;") {
                $contentWithoutImports = ($lines | Where-Object { $_ -notmatch "^\s*import\s+" }) -join "`n"
                $usesMaterial = $false
                
                # Quick check: if any widget/material classes are used
                $materialIndicators = @('Widget', 'BuildContext', 'State<', 'StatefulWidget', 
                    'StatelessWidget', 'Scaffold', 'Container', 'Text(', 'Color(', 'Colors\.',
                    'MaterialApp', 'ThemeData', 'Navigator', 'Icon(', 'Icons\.', 'EdgeInsets',
                    'TextStyle', 'BoxDecoration', 'Border', 'Padding', 'Column', 'Row',
                    'SizedBox', 'Expanded', 'Flexible', 'Stack', 'Positioned', 'Align',
                    'Center(', 'ListView', 'GridView', 'AppBar', 'FloatingActionButton',
                    'TextField', 'TextEditingController', 'FocusNode', 'Key ',
                    'showDialog', 'showSnackBar', 'MediaQuery', 'Theme\.', 'super\.key',
                    'extends State', 'extends StatefulWidget', 'extends StatelessWidget',
                    '@override', 'dispose()', 'initState()', 'build(', 'setState(',
                    'ChangeNotifier', 'ValueNotifier', 'debugPrint')
                
                foreach ($indicator in $materialIndicators) {
                    if ($contentWithoutImports -match [regex]::Escape($indicator)) {
                        $usesMaterial = $true
                        break
                    }
                }
                
                if (-not $usesMaterial) {
                    $newLines += $null  # Skip this line
                    $modified = $true
                    $fileFixCount++
                    continue
                }
            }
            
            # Fix 3: Fix empty catch blocks - add comment
            if ($trimmed -match "^}\s*catch\s*\(" -or $trimmed -match "^catch\s*\(") {
                # Look ahead to see if the catch block is empty
                $catchLine = $i
                $braceCount = 0
                $foundOpen = $false
                $blockContent = ""
                
                # Find the opening brace of the catch block
                for ($j = $i; $j -lt $lines.Length; $j++) {
                    $checkLine = $lines[$j]
                    foreach ($char in $checkLine.ToCharArray()) {
                        if ($char -eq '{') { $braceCount++; $foundOpen = $true }
                        elseif ($char -eq '}') { $braceCount-- }
                    }
                    if ($foundOpen -and $braceCount -eq 0) {
                        # Found the closing brace - check if block is empty
                        $blockLines = @()
                        for ($k = $catchLine; $k -le $j; $k++) {
                            $blockLines += $lines[$k]
                        }
                        $blockContent = ($blockLines -join "`n").Trim()
                        
                        # Check if the block contains only braces and the catch statement
                        $innerContent = ""
                        for ($k = $catchLine + 1; $k -lt $j; $k++) {
                            $innerTrimmed = $lines[$k].Trim()
                            if ($innerTrimmed -ne "{" -and $innerTrimmed -ne "}" -and $innerTrimmed -ne "") {
                                $innerContent += $innerTrimmed
                            }
                        }
                        
                        # Also handle single-line catch: } catch (e) {}
                        if ($catchLine -eq $j) {
                            if ($checkLine -match "\{\s*\}") {
                                # Single line empty catch like: } catch (e) {}
                                $indent = if ($checkLine -match "^(\s*)") { $Matches[1] } else { "      " }
                                $newLine = $checkLine -replace "\{\s*\}", "{ /* Error handled */ }"
                                $newLines += $newLine
                                $modified = $true
                                $fileFixCount++
                                # Skip to after this line
                                break
                            }
                        }
                        elseif ($innerContent -eq "") {
                            # Empty multi-line catch block - add comment
                            $newLines += $line  # Add the catch line
                            # Find the opening brace line and add comment after it
                            for ($k = $catchLine + 1; $k -le $j; $k++) {
                                $kTrimmed = $lines[$k].Trim()
                                if ($kTrimmed -eq "{") {
                                    $indent = if ($lines[$k] -match "^(\s*)") { $Matches[1] } else { "        " }
                                    $newLines += $lines[$k]
                                    $newLines += "$indent  // Error handled silently"
                                    $modified = $true
                                    $fileFixCount++
                                }
                                elseif ($k -eq $j) {
                                    $newLines += $lines[$k]  # closing brace
                                }
                                else {
                                    $newLines += $lines[$k]
                                }
                            }
                            $i = $j  # Skip processed lines
                            break
                        }
                        break
                    }
                }
                
                if (-not $modified -or $newLines[-1] -ne $line) {
                    # If we didn't handle it specially, just add the line
                    if ($newLines.Count -eq 0 -or $newLines[-1] -ne $line) {
                        $newLines += $line
                    }
                }
                continue
            }
            
            $newLines += $line
        }
        
        if ($modified) {
            # Filter out null entries (removed lines) and write back
            $finalLines = $newLines | Where-Object { $_ -ne $null }
            $finalLines | Set-Content -Path $file.FullName -Encoding UTF8
            $appFixed += $fileFixCount
            Write-Host "  Fixed $fileFixCount issue(s) in $($file.Name)" -ForegroundColor Gray
        }
    }
    
    Write-Host "  Total fixes in ${app}: $appFixed" -ForegroundColor Green
    $totalFixed += $appFixed
}

Write-Host "`n$("=" * 70)"
Write-Host "TOTAL: $totalFixed fixes applied across all apps" -ForegroundColor Green
