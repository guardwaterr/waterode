#!/bin/bash

# ============================================
# WATER GUARD - Keystore Generation Script
# ============================================
# 
# This script generates a JKS keystore for signing Android applications.
# It prompts for company/organization details ONLY and does NOT collect
# any system information, IP addresses, or personal data.
#
# PRIVACY NOTICE:
#   - This script does NOT read any system/user/IP/location data
#   - This script does NOT auto-fill any values
#   - All inputs are provided manually by the user
#   - No data is transmitted anywhere
#
# Usage: ./generate-keystore.sh
# ============================================

set -e

# ============================================
# CONFIGURATION
# ============================================
KEYSTORE_FILE="waterguard-release.jks"
KEYSTORE_VALIDITY=10950  # ~30 years

# ============================================
# COLORS
# ============================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
GRAY='\033[0;37m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# ============================================
# BANNER
# ============================================
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  WATER GUARD - Keystore Generator${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
echo -e "${YELLOW}PRIVACY NOTICE:${NC}"
echo -e "${YELLOW}  - This script does NOT collect system information${NC}"
echo -e "${YELLOW}  - This script does NOT read IP or location data${NC}"
echo -e "${YELLOW}  - This script does NOT auto-fill any values${NC}"
echo -e "${YELLOW}  - All inputs are provided manually by you${NC}"
echo ""

# ============================================
# CHECK PREREQUISITES
# ============================================
echo -e "${GRAY}Checking prerequisites...${NC}"

if ! command -v keytool &> /dev/null; then
    echo ""
    echo -e "${RED}ERROR: 'keytool' not found!${NC}"
    echo ""
    echo -e "${YELLOW}Please ensure Java JDK is installed and keytool is in your PATH.${NC}"
    echo -e "${CYAN}Download JDK from: https://adoptium.net/${NC}"
    exit 1
fi

echo -e "${GREEN}  Found keytool: $(which keytool)${NC}"
echo ""

# ============================================
# HELPER FUNCTIONS
# ============================================

# Read required input (non-empty)
read_required() {
    local prompt="$1"
    local example="$2"
    local value=""
    
    while [ -z "$value" ]; do
        if [ -n "$example" ]; then
            echo -en "${WHITE}${prompt}${NC} ${GRAY}(e.g., ${example})${NC}: "
        else
            echo -en "${WHITE}${prompt}${NC}: "
        fi
        read value
        
        if [ -z "$value" ]; then
            echo -e "${RED}  This field is required. Please enter a value.${NC}"
        fi
    done
    
    echo "$value"
}

# Read password (hidden input)
read_password() {
    local prompt="$1"
    local min_length="${2:-6}"
    local password=""
    
    while [ ${#password} -lt $min_length ]; do
        echo -en "${WHITE}${prompt} (min ${min_length} chars): ${NC}"
        read -s password
        echo ""
        
        if [ ${#password} -lt $min_length ]; then
            echo -e "${RED}  Password must be at least ${min_length} characters.${NC}"
        fi
    done
    
    echo "$password"
}

# ============================================
# COLLECT USER INPUT
# ============================================
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  ENTER COMPANY/ORGANIZATION DETAILS${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
echo -e "${GRAY}Please provide the following information.${NC}"
echo -e "${GRAY}Press Enter after each input.${NC}"
echo ""

echo -e "${MAGENTA}--- Organization Information ---${NC}"
COMPANY_NAME=$(read_required "1. Company/Organization Name" "Water Guard Inc")
ORG_UNIT=$(read_required "2. Organizational Unit/Department" "Mobile Development")
CITY=$(read_required "3. City/Locality" "San Francisco")
STATE=$(read_required "4. State/Province" "California")
COUNTRY_CODE=$(read_required "5. Country Code (2 letters)" "US")
EMAIL=$(read_required "6. Contact Email" "dev@waterguard.com")

echo ""
echo -e "${MAGENTA}--- Keystore Credentials ---${NC}"
KEY_ALIAS=$(read_required "7. Key Alias" "waterguard-key")
echo ""
echo -e "${YELLOW}IMPORTANT: Remember these passwords! You will need them for GitHub Secrets.${NC}"
STORE_PASSWORD=$(read_password "8. Keystore Password")
KEY_PASSWORD=$(read_password "9. Key Password")

# Validate country code
if [ ${#COUNTRY_CODE} -ne 2 ]; then
    echo ""
    echo -e "${YELLOW}WARNING: Country code should be 2 letters (e.g., US, UK, CA, DE).${NC}"
    echo -e "${YELLOW}Continuing with provided value: ${COUNTRY_CODE}${NC}"
fi

# ============================================
# CONFIRM DETAILS
# ============================================
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  CONFIRM YOUR DETAILS${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
echo -e "${WHITE}  Company Name:        ${COMPANY_NAME}${NC}"
echo -e "${WHITE}  Organizational Unit: ${ORG_UNIT}${NC}"
echo -e "${WHITE}  City:                ${CITY}${NC}"
echo -e "${WHITE}  State:               ${STATE}${NC}"
echo -e "${WHITE}  Country Code:        ${COUNTRY_CODE}${NC}"
echo -e "${WHITE}  Email:               ${EMAIL}${NC}"
echo -e "${WHITE}  Key Alias:           ${KEY_ALIAS}${NC}"
echo -e "${GRAY}  Passwords:           [HIDDEN]${NC}"
echo ""

echo -en "Is this correct? (yes/no): "
read CONFIRM

if [[ ! "$CONFIRM" =~ ^(y|yes)$ ]]; then
    echo ""
    echo -e "${YELLOW}Aborted. Please run the script again.${NC}"
    exit 0
fi

# ============================================
# GENERATE KEYSTORE
# ============================================
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  GENERATING KEYSTORE${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Build Distinguished Name (DN)
DN="CN=${COMPANY_NAME}, OU=${ORG_UNIT}, O=${COMPANY_NAME}, L=${CITY}, ST=${STATE}, C=${COUNTRY_CODE}"

# Check if file already exists
if [ -f "$KEYSTORE_FILE" ]; then
    echo -e "${YELLOW}WARNING: ${KEYSTORE_FILE} already exists!${NC}"
    echo -en "Overwrite? (yes/no): "
    read OVERWRITE
    if [[ ! "$OVERWRITE" =~ ^(y|yes)$ ]]; then
        echo -e "${YELLOW}Aborted.${NC}"
        exit 0
    fi
    rm -f "$KEYSTORE_FILE"
fi

echo -e "${GRAY}Generating keystore...${NC}"

# Generate keystore
keytool -genkeypair \
    -v \
    -keystore "$KEYSTORE_FILE" \
    -keyalg RSA \
    -keysize 2048 \
    -validity "$KEYSTORE_VALIDITY" \
    -alias "$KEY_ALIAS" \
    -storepass "$STORE_PASSWORD" \
    -keypass "$KEY_PASSWORD" \
    -dname "$DN"

# Verify keystore was created
if [ ! -f "$KEYSTORE_FILE" ]; then
    echo ""
    echo -e "${RED}ERROR: Keystore file was not created${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Keystore generated successfully!${NC}"
echo -e "${WHITE}  File: $(pwd)/${KEYSTORE_FILE}${NC}"
echo -e "${WHITE}  Size: $(stat -f%z "$KEYSTORE_FILE" 2>/dev/null || stat -c%s "$KEYSTORE_FILE") bytes${NC}"

# ============================================
# ENCODE TO BASE64
# ============================================
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  BASE64 ENCODING${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

BASE64_FILE="keystore-base64.txt"

# Encode without line wrapping
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    base64 -i "$KEYSTORE_FILE" -o "$BASE64_FILE"
else
    # Linux
    base64 -w 0 "$KEYSTORE_FILE" > "$BASE64_FILE"
fi

echo -e "${GREEN}Base64 encoding complete!${NC}"
echo -e "${WHITE}  File: $(pwd)/${BASE64_FILE}${NC}"
echo -e "${WHITE}  Length: $(wc -c < "$BASE64_FILE" | tr -d ' ') characters${NC}"

# ============================================
# GITHUB SECRETS INSTRUCTIONS
# ============================================
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  GITHUB SECRETS SETUP${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
echo -e "${YELLOW}Add the following secrets to your GitHub repository:${NC}"
echo ""
echo -e "${GRAY}  Repository → Settings → Secrets and variables → Actions → New repository secret${NC}"
echo ""
echo -e "${GRAY}┌─────────────────────────────────┬────────────────────────────────────┐${NC}"
echo -e "${GRAY}│ Secret Name                     │ Value                              │${NC}"
echo -e "${GRAY}├─────────────────────────────────┼────────────────────────────────────┤${NC}"
echo -e "${WHITE}│ WATERGUARD_KEYSTORE_BASE64      │ Contents of keystore-base64.txt   │${NC}"
echo -e "${WHITE}│ WATERGUARD_STORE_PASSWORD       │ Your keystore password             │${NC}"
echo -e "${WHITE}│ WATERGUARD_KEY_ALIAS            │ ${KEY_ALIAS}${NC}"
echo -e "${WHITE}│ WATERGUARD_KEY_PASSWORD         │ Your key password                  │${NC}"
echo -e "${GRAY}└─────────────────────────────────┴────────────────────────────────────┘${NC}"
echo ""

# ============================================
# SECURITY REMINDERS
# ============================================
echo -e "${RED}============================================${NC}"
echo -e "${RED}  IMPORTANT SECURITY NOTES${NC}"
echo -e "${RED}============================================${NC}"
echo ""
echo -e "${YELLOW}1. NEVER commit these files to git:${NC}"
echo -e "${WHITE}   - ${KEYSTORE_FILE}${NC}"
echo -e "${WHITE}   - keystore-base64.txt${NC}"
echo -e "${WHITE}   - key.properties${NC}"
echo ""
echo -e "${YELLOW}2. BACKUP your keystore securely:${NC}"
echo -e "${WHITE}   - Store in a password manager${NC}"
echo -e "${WHITE}   - Keep offline backup in secure location${NC}"
echo -e "${WHITE}   - Losing the keystore means you cannot update your app!${NC}"
echo ""
echo -e "${YELLOW}3. AFTER adding secrets to GitHub:${NC}"
echo -e "${WHITE}   - Delete keystore-base64.txt from your computer${NC}"
echo -e "${WHITE}   - Move ${KEYSTORE_FILE} to a secure backup location${NC}"
echo ""
echo -e "${YELLOW}4. Files are already in .gitignore but verify before committing!${NC}"
echo ""

# ============================================
# DONE
# ============================================
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  KEYSTORE GENERATION COMPLETE!${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo -e "${CYAN}Next steps:${NC}"
echo -e "${WHITE}  1. Copy the content of keystore-base64.txt${NC}"
echo -e "${WHITE}  2. Add all 4 secrets to GitHub${NC}"
echo -e "${WHITE}  3. Push to trigger the workflow${NC}"
echo -e "${WHITE}  4. Securely delete/backup the generated files${NC}"
echo ""
