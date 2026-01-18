<#
.SYNOPSIS
    Water Guard - Keystore Generation Script
    
.DESCRIPTION
    This script generates a JKS keystore for signing Android applications.
    It prompts for company/organization details ONLY and does NOT collect
    any system information, IP addresses, or personal data.
    
    The script outputs:
    - A keystore file (waterguard-release.jks)
    - Base64-encoded keystore content
    - Instructions for GitHub Secrets setup
    
.NOTES
    PRIVACY NOTICE:
    - This script does NOT read any system/user/IP/location data
    - This script does NOT auto-fill any values
    - All inputs are provided manually by the user
    - No data is transmitted anywhere
    
.EXAMPLE
    .\generate-keystore.ps1
#>

# ============================================
# CONFIGURATION
# ============================================
$ErrorActionPreference = "Stop"
$KeystoreFileName = "waterguard-release.jks"
$KeystoreValidityDays = 10950  # ~30 years

# ============================================
# BANNER
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  WATER GUARD - Keystore Generator" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "PRIVACY NOTICE:" -ForegroundColor Yellow
Write-Host "  - This script does NOT collect system information" -ForegroundColor Yellow
Write-Host "  - This script does NOT read IP or location data" -ForegroundColor Yellow
Write-Host "  - This script does NOT auto-fill any values" -ForegroundColor Yellow
Write-Host "  - All inputs are provided manually by you" -ForegroundColor Yellow
Write-Host ""

# ============================================
# CHECK PREREQUISITES
# ============================================
Write-Host "Checking prerequisites..." -ForegroundColor Gray

# Check if keytool is available
$keytoolPath = $null
$javaHome = $env:JAVA_HOME

if ($javaHome -and (Test-Path "$javaHome\bin\keytool.exe")) {
    $keytoolPath = "$javaHome\bin\keytool.exe"
} else {
    # Try to find keytool in PATH
    try {
        $keytoolCheck = Get-Command keytool -ErrorAction SilentlyContinue
        if ($keytoolCheck) {
            $keytoolPath = $keytoolCheck.Source
        }
    } catch {
        # Continue to error message
    }
}

if (-not $keytoolPath) {
    Write-Host ""
    Write-Host "ERROR: 'keytool' not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please ensure Java JDK is installed and either:" -ForegroundColor Yellow
    Write-Host "  1. JAVA_HOME environment variable is set correctly" -ForegroundColor Yellow
    Write-Host "  2. keytool is available in your system PATH" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Download JDK from: https://adoptium.net/" -ForegroundColor Cyan
    exit 1
}

Write-Host "  Found keytool: $keytoolPath" -ForegroundColor Green
Write-Host ""

# ============================================
# COLLECT USER INPUT (Manual Only)
# ============================================
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  ENTER COMPANY/ORGANIZATION DETAILS" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Please provide the following information." -ForegroundColor Gray
Write-Host "Press Enter after each input." -ForegroundColor Gray
Write-Host ""

# Function to read non-empty input
function Read-RequiredInput {
    param (
        [string]$Prompt,
        [string]$Example
    )
    
    do {
        Write-Host "$Prompt" -ForegroundColor White -NoNewline
        if ($Example) {
            Write-Host " (e.g., $Example)" -ForegroundColor DarkGray -NoNewline
        }
        Write-Host ": " -NoNewline
        $input = Read-Host
        
        if ([string]::IsNullOrWhiteSpace($input)) {
            Write-Host "  This field is required. Please enter a value." -ForegroundColor Red
        }
    } while ([string]::IsNullOrWhiteSpace($input))
    
    return $input.Trim()
}

# Function to read secure input (passwords)
function Read-SecureInput {
    param (
        [string]$Prompt,
        [int]$MinLength = 6
    )
    
    do {
        Write-Host "$Prompt (min $MinLength chars): " -ForegroundColor White -NoNewline
        $secureString = Read-Host -AsSecureString
        $plainText = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
            [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureString)
        )
        
        if ($plainText.Length -lt $MinLength) {
            Write-Host "  Password must be at least $MinLength characters." -ForegroundColor Red
        }
    } while ($plainText.Length -lt $MinLength)
    
    return $plainText
}

# Collect company details (6+ fields as required)
Write-Host "--- Organization Information ---" -ForegroundColor Magenta
$companyName = Read-RequiredInput -Prompt "1. Company/Organization Name" -Example "Water Guard Inc"
$organizationalUnit = Read-RequiredInput -Prompt "2. Organizational Unit/Department" -Example "Mobile Development"
$city = Read-RequiredInput -Prompt "3. City/Locality" -Example "San Francisco"
$state = Read-RequiredInput -Prompt "4. State/Province" -Example "California"
$countryCode = Read-RequiredInput -Prompt "5. Country Code (2 letters)" -Example "US"
$email = Read-RequiredInput -Prompt "6. Contact Email" -Example "dev@waterguard.com"

Write-Host ""
Write-Host "--- Keystore Credentials ---" -ForegroundColor Magenta
$keyAlias = Read-RequiredInput -Prompt "7. Key Alias" -Example "waterguard-key"
Write-Host ""
Write-Host "IMPORTANT: Remember these passwords! You will need them for GitHub Secrets." -ForegroundColor Yellow
$storePassword = Read-SecureInput -Prompt "8. Keystore Password"
$keyPassword = Read-SecureInput -Prompt "9. Key Password"

# Validate country code
if ($countryCode.Length -ne 2) {
    Write-Host ""
    Write-Host "WARNING: Country code should be 2 letters (e.g., US, UK, CA, DE)." -ForegroundColor Yellow
    Write-Host "Continuing with provided value: $countryCode" -ForegroundColor Yellow
}

# ============================================
# CONFIRM DETAILS
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  CONFIRM YOUR DETAILS" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Company Name:        $companyName" -ForegroundColor White
Write-Host "  Organizational Unit: $organizationalUnit" -ForegroundColor White
Write-Host "  City:                $city" -ForegroundColor White
Write-Host "  State:               $state" -ForegroundColor White
Write-Host "  Country Code:        $countryCode" -ForegroundColor White
Write-Host "  Email:               $email" -ForegroundColor White
Write-Host "  Key Alias:           $keyAlias" -ForegroundColor White
Write-Host "  Passwords:           [HIDDEN]" -ForegroundColor DarkGray
Write-Host ""

$confirm = Read-Host "Is this correct? (yes/no)"
if ($confirm -notmatch "^(y|yes)$") {
    Write-Host ""
    Write-Host "Aborted. Please run the script again." -ForegroundColor Yellow
    exit 0
}

# ============================================
# GENERATE KEYSTORE
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  GENERATING KEYSTORE" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Build Distinguished Name (DN)
$distinguishedName = "CN=$companyName, OU=$organizationalUnit, O=$companyName, L=$city, ST=$state, C=$countryCode"

# Output file path (current directory)
$outputPath = Join-Path -Path (Get-Location) -ChildPath $KeystoreFileName

# Check if file already exists
if (Test-Path $outputPath) {
    Write-Host "WARNING: $KeystoreFileName already exists!" -ForegroundColor Yellow
    $overwrite = Read-Host "Overwrite? (yes/no)"
    if ($overwrite -notmatch "^(y|yes)$") {
        Write-Host "Aborted." -ForegroundColor Yellow
        exit 0
    }
    Remove-Item $outputPath -Force
}

Write-Host "Generating keystore..." -ForegroundColor Gray

# Generate keystore using keytool
$keytoolArgs = @(
    "-genkeypair",
    "-v",
    "-keystore", "`"$outputPath`"",
    "-keyalg", "RSA",
    "-keysize", "2048",
    "-validity", "$KeystoreValidityDays",
    "-alias", "`"$keyAlias`"",
    "-storepass", "`"$storePassword`"",
    "-keypass", "`"$keyPassword`"",
    "-dname", "`"$distinguishedName`""
)

try {
    $process = Start-Process -FilePath $keytoolPath -ArgumentList $keytoolArgs -NoNewWindow -Wait -PassThru
    
    if ($process.ExitCode -ne 0) {
        Write-Host ""
        Write-Host "ERROR: Failed to generate keystore (exit code: $($process.ExitCode))" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host ""
    Write-Host "ERROR: Failed to run keytool: $_" -ForegroundColor Red
    exit 1
}

# Verify keystore was created
if (-not (Test-Path $outputPath)) {
    Write-Host ""
    Write-Host "ERROR: Keystore file was not created" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Keystore generated successfully!" -ForegroundColor Green
Write-Host "  File: $outputPath" -ForegroundColor White
Write-Host "  Size: $((Get-Item $outputPath).Length) bytes" -ForegroundColor White

# ============================================
# ENCODE TO BASE64
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  BASE64 ENCODING" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$keystoreBytes = [System.IO.File]::ReadAllBytes($outputPath)
$keystoreBase64 = [System.Convert]::ToBase64String($keystoreBytes)

# Save base64 to file
$base64FilePath = Join-Path -Path (Get-Location) -ChildPath "keystore-base64.txt"
$keystoreBase64 | Out-File -FilePath $base64FilePath -Encoding ASCII -NoNewline

Write-Host "Base64 encoding complete!" -ForegroundColor Green
Write-Host "  File: $base64FilePath" -ForegroundColor White
Write-Host "  Length: $($keystoreBase64.Length) characters" -ForegroundColor White

# ============================================
# GITHUB SECRETS INSTRUCTIONS
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  GITHUB SECRETS SETUP" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Add the following secrets to your GitHub repository:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Repository → Settings → Secrets and variables → Actions → New repository secret" -ForegroundColor Gray
Write-Host ""
Write-Host "┌─────────────────────────────────┬────────────────────────────────────┐" -ForegroundColor DarkGray
Write-Host "│ Secret Name                     │ Value                              │" -ForegroundColor DarkGray
Write-Host "├─────────────────────────────────┼────────────────────────────────────┤" -ForegroundColor DarkGray
Write-Host "│ WATERGUARD_KEYSTORE_BASE64      │ Contents of keystore-base64.txt   │" -ForegroundColor White
Write-Host "│ WATERGUARD_STORE_PASSWORD       │ Your keystore password             │" -ForegroundColor White
Write-Host "│ WATERGUARD_KEY_ALIAS            │ $keyAlias" -ForegroundColor White
Write-Host "│ WATERGUARD_KEY_PASSWORD         │ Your key password                  │" -ForegroundColor White
Write-Host "└─────────────────────────────────┴────────────────────────────────────┘" -ForegroundColor DarkGray
Write-Host ""

# ============================================
# SECURITY REMINDERS
# ============================================
Write-Host "============================================" -ForegroundColor Red
Write-Host "  IMPORTANT SECURITY NOTES" -ForegroundColor Red
Write-Host "============================================" -ForegroundColor Red
Write-Host ""
Write-Host "1. NEVER commit these files to git:" -ForegroundColor Yellow
Write-Host "   - $KeystoreFileName" -ForegroundColor White
Write-Host "   - keystore-base64.txt" -ForegroundColor White
Write-Host "   - key.properties" -ForegroundColor White
Write-Host ""
Write-Host "2. BACKUP your keystore securely:" -ForegroundColor Yellow
Write-Host "   - Store in a password manager" -ForegroundColor White
Write-Host "   - Keep offline backup in secure location" -ForegroundColor White
Write-Host "   - Losing the keystore means you cannot update your app!" -ForegroundColor White
Write-Host ""
Write-Host "3. AFTER adding secrets to GitHub:" -ForegroundColor Yellow
Write-Host "   - Delete keystore-base64.txt from your computer" -ForegroundColor White
Write-Host "   - Move $KeystoreFileName to a secure backup location" -ForegroundColor White
Write-Host ""
Write-Host "4. Files are already in .gitignore but verify before committing!" -ForegroundColor Yellow
Write-Host ""

# ============================================
# DONE
# ============================================
Write-Host "============================================" -ForegroundColor Green
Write-Host "  KEYSTORE GENERATION COMPLETE!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Copy the content of keystore-base64.txt" -ForegroundColor White
Write-Host "  2. Add all 4 secrets to GitHub" -ForegroundColor White
Write-Host "  3. Push to trigger the workflow" -ForegroundColor White
Write-Host "  4. Securely delete/backup the generated files" -ForegroundColor White
Write-Host ""
