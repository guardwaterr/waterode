# Water Guard - CI/CD Setup Guide

This document explains how to set up automated signed release builds for the Water Guard Android application using GitHub Actions.

## Privacy & Security Notice

**IMPORTANT**: The keystore generation script included in this repository:

- ✅ Does **NOT** collect any system information
- ✅ Does **NOT** read IP addresses or location data  
- ✅ Does **NOT** auto-fill any values
- ✅ Only uses manually-provided company/organization details
- ✅ Generates everything locally on your machine
- ✅ Does **NOT** transmit any data anywhere

All sensitive information (keystore, passwords) is handled securely through GitHub Secrets and is never committed to the repository.

---

## Overview

The CI/CD pipeline automatically:

1. **Builds** signed APK and AAB files on every push to `main`, `master`, `release/*` branches, or version tags
2. **Signs** builds using a keystore stored securely in GitHub Secrets
3. **Uploads** build artifacts for download
4. **Cleans up** sensitive files after the build

---

## Quick Start

### Step 1: Generate Your Keystore

Run the keystore generation script for your platform:

**Windows (PowerShell):**
```powershell
cd scripts
.\generate-keystore.ps1
```

**macOS/Linux (Bash):**
```bash
cd scripts
chmod +x generate-keystore.sh
./generate-keystore.sh
```

The script will prompt you for:

| Input | Description | Example |
|-------|-------------|---------|
| Company/Organization Name | Your company name | Water Guard Inc |
| Organizational Unit | Department/team | Mobile Development |
| City | Your city | San Francisco |
| State | Your state/province | California |
| Country Code | 2-letter code | US |
| Contact Email | Developer email | dev@waterguard.com |
| Key Alias | Identifier for the key | waterguard-key |
| Keystore Password | Password for keystore | (min 6 characters) |
| Key Password | Password for key | (min 6 characters) |

After completion, two files will be generated:
- `waterguard-release.jks` - The keystore file
- `keystore-base64.txt` - Base64-encoded keystore

### Step 2: Add GitHub Secrets

1. Go to your repository on GitHub
2. Navigate to **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret** for each:

| Secret Name | Value |
|-------------|-------|
| `WATERGUARD_KEYSTORE_BASE64` | Contents of `keystore-base64.txt` |
| `WATERGUARD_STORE_PASSWORD` | Your keystore password |
| `WATERGUARD_KEY_ALIAS` | Your key alias (e.g., `water-key`) |
| `WATERGUARD_KEY_PASSWORD` | Your key password |

### Step 3: Trigger the Workflow

The workflow runs automatically on:

- Push to `main` or `master` branch
- Push to any `release/*` branch
- Push of version tags (e.g., `v1.0.0`)
- Manual trigger via GitHub Actions UI

**To trigger manually:**
1. Go to **Actions** tab in your repository
2. Select **Build Signed Release**
3. Click **Run workflow**

### Step 4: Download Artifacts

After a successful build:

1. Go to the **Actions** tab
2. Click on the completed workflow run
3. Scroll to **Artifacts** section
4. Download:
   - `WaterGuard-Release-APK` - The signed APK file
   - `WaterGuard-Release-AAB` - The signed App Bundle for Play Store

---

## File Structure

```
project/
├── .github/
│   └── workflows/
│       └── build-release.yml    # GitHub Actions workflow
├── android/
│   └── app/
│       ├── build.gradle.kts     # Android build config with signing
│       └── proguard-rules.pro   # ProGuard/R8 rules
├── scripts/
│   ├── generate-keystore.ps1    # Windows keystore generator
│   └── generate-keystore.sh     # macOS/Linux keystore generator
├── .gitignore                   # Excludes sensitive files
└── CI_CD_README.md              # This file
```

---

## Security Best Practices

### What's Protected

- ✅ Keystore decoded at runtime, deleted after build
- ✅ Passwords never printed to logs
- ✅ Secrets masked in GitHub Actions output
- ✅ Sensitive files in `.gitignore`
- ✅ Workflow only runs on trusted branches

### What You Should Do

1. **Backup your keystore** securely (password manager, encrypted drive)
2. **Delete `keystore-base64.txt`** after adding to GitHub Secrets
3. **Never commit** keystore files or passwords
4. **Rotate secrets** if team members change or exposure is suspected
5. **Use environment-level secrets** for production if desired

### Files to NEVER Commit

```
*.jks
*.keystore
key.properties
keystore-base64.txt
```

These are already in `.gitignore`.

---

## Troubleshooting

### Build Fails: "Secret not set"

**Error:** `WATERGUARD_KEYSTORE_BASE64 secret is not set`

**Solution:** Verify all 4 secrets are added in GitHub Settings → Secrets.

### Build Fails: "Failed to decode keystore"

**Cause:** Base64 content may have extra whitespace or line breaks.

**Solution:** 
1. Re-generate the keystore
2. Ensure `keystore-base64.txt` has no line breaks
3. Copy the entire content without trailing newlines

### Build Fails: "validateSigningRelease" error

**Cause:** Signing configuration issue.

**Solution:** 
1. Verify `WATERGUARD_KEY_ALIAS` matches exactly what you entered during generation
2. Check passwords are correct
3. Ensure keystore was generated with RSA algorithm

### Workflow Doesn't Trigger

**Cause:** Branch name doesn't match workflow triggers.

**Solution:** Push to `main`, `master`, `release/*`, or create a version tag (`v1.0.0`).

### ProGuard Errors

If you see errors about missing Google Play Core classes:

**Solution:** The `proguard-rules.pro` file already includes necessary `-dontwarn` rules. If you add new dependencies that reference Play Core, add similar rules.

---

## Manual Local Build

To build a signed release locally:

1. Create `android/key.properties`:
   ```properties
   storePassword=YOUR_STORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=YOUR_KEY_ALIAS
   storeFile=waterguard-release.jks
   ```

2. Copy your keystore to `android/app/waterguard-release.jks`

3. Build:
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```

4. **Important:** Delete `key.properties` and keystore after building

---

## Workflow Customization

### Change Build Triggers

Edit `.github/workflows/build-release.yml`:

```yaml
on:
  push:
    branches:
      - main
      - develop  # Add more branches
    tags:
      - 'v*.*.*'
      - 'beta-*'  # Add more tag patterns
```

### Change Flutter Version

Edit the workflow:

```yaml
- name: Setup Flutter
  uses: subosito/flutter-action@v2
  with:
    flutter-version: '3.24.0'  # Change version
```

### Add Additional Build Types

To build debug APK alongside release:

```yaml
- name: Build Debug APK
  run: flutter build apk --debug
```

---

## Support

If you encounter issues:

1. Check the [Troubleshooting](#troubleshooting) section
2. Review GitHub Actions logs for detailed error messages
3. Ensure all secrets are correctly configured
4. Verify your keystore was generated correctly

---

## License

This CI/CD configuration is part of the Water Guard project.
