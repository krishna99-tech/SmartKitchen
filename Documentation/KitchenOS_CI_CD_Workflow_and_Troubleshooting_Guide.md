# KitchenOS CI/CD Automation & Troubleshooting Guide
**End-to-End Flutter Release Pipeline, Root Cause Analysis & Security Hardening**

---

## 1. Executive Summary & Pipeline Overview

The KitchenOS Android mobile application build and release lifecycle is fully automated via GitHub Actions in [`.github/workflows/build-and-sync-apk.yml`](file:///c:/Users/vakav/flutterapps/newsmartkitchen/.github/workflows/build-and-sync-apk.yml).

The workflow executes on push events to `work-from-8e09dc8` or `main` (when code changes inside `flutterapp/` occur) or via manual trigger (`workflow_dispatch`). It performs automated semantic version bumping, dependency caching, environment variable synthesis, release signing keystore management, native ARM64 compilation, and direct publication to **GitHub Releases**.

```mermaid
flowchart TD
    A["Git Push / Manual Trigger"] --> B["Stage 1: Checkout Repository\n(fetch-depth: 0 for full git history)"]
    B --> C["Stage 2: Version Computation\n(Git tags & commit increment)"]
    C --> D["Stage 3: Setup Java 17 & Flutter SDK\n(Pub cache & toolchain)"]
    D --> E["Stage 4: Environment & Path Scrubbing\n(Inject secrets into .env, strip Windows paths)"]
    E --> F["Stage 5: Keystore Provisioning\n(Restore KEYSTORE_BASE64 from GitHub Secrets)"]
    F --> G["Stage 6: Compile Release Binary\n(flutter build apk --release -> 104.3MB)"]
    G --> H["Stage 7: Publish to GitHub Releases\n(Upload KitchenOS.apk & release notes)"]
```

---

## 2. Comprehensive Root Cause Analysis of Encountered Failures

During the engineering of this pipeline, 5 critical failure modes were diagnosed and resolved:

| Failure Mode & Error Log | Root Cause Analysis | Engineering Solution & Prevention |
| :--- | :--- | :--- |
| **1. Gradle Java Home Invalid**<br>`Value 'C:/Program Files/.../jdk' given for org.gradle.java.home is invalid` | A developer's local Windows Java path was committed in `android/gradle.properties`. On the Ubuntu CI runner, this path does not exist, crashing Gradle immediately. | Added automated sanitization in CI step:<br>`sed -i '/org.gradle.java.home/d' android/gradle.properties`<br>Local machine paths are stripped dynamically prior to build. |
| **2. Missing Flutter Asset**<br>`No file or variants found for asset: .env` | `pubspec.yaml` declared `.env` as an asset to bundle into the app. However, `.env` is `.gitignore`d to prevent secret leakage. CI checkouts lacked `.env`, halting the Flutter build. | Configured workflow to dynamically construct `.env` on the fly from `secrets.ENV_FILE` (or `.env.example`) and inject API / WebSocket endpoints via regex before compilation. |
| **3. Missing Release Signing Config**<br>`SigningConfig "release" is missing required property "storeFile"` | `android/app/build.gradle.kts` unconditionally enforced release signing against `key.properties`. Since `key.properties` and keystores are gitignored, CI failed packaging. | 1. Modified `build.gradle.kts` to conditionally check for `key.properties` and safely fall back to debug signing if not found.<br>2. Configured CI runner to restore release keystore before compilation. |
| **4. GitHub Release 404 Not Found**<br>`⚠️ GitHub release failed with status: 404 {"message":"Not Found"}` | In GitHub's security architecture, API calls to private repositories return **404 Not Found** instead of 403 when authentication lacks write permissions. The repository default was set to **Read-only**. | Configured GitHub Repository Settings:<br>`Settings > Actions > General > Workflow permissions` $\rightarrow$ set to **Read and write permissions**.<br>Explicitly declared `permissions: contents: write` in workflow YAML. |
| **5. Android Package Conflict**<br>`App is not installed as package conflicts with an existing package` | Each ephemeral GitHub runner VM generated a new random RSA keystore (`keytool -genkey`). Because Android requires all updates to share the exact same cryptographic signature as the installed APK, Android blocked installation. | Exported the fixed developer keystore as Base64 into GitHub Secrets (`KEYSTORE_BASE64`). The workflow now decodes this exact keystore on every run, ensuring permanent signature continuity across all builds. |

---

## 3. Deep Dive: Android Keystore Continuity Architecture

Android applications are identified by a unique cryptographic pair:
$$\text{Application Identity} = (\text{Application ID}, \text{Signing Certificate Fingerprint})$$

* If you install a debug build via `flutter run`, it is signed with Android's default debug key (`SHA256: ...`).
* If you then install a release build signed with a release key, Android **rejects** the update with `conflicts with existing package`.
* Similarly, if every CI build generates a new key with `keytool`, build $N+1$ cannot update build $N$.

### Solution Implemented in Workflow:

```bash
# Ensure keystore exists on CI runner
if [ ! -f android/key.properties ]; then
  echo "Configuring release keystore for CI..."
  if [ -n "$KEYSTORE_BASE64" ]; then
    echo "Restoring permanent release keystore from secrets..."
    echo "$KEYSTORE_BASE64" | base64 -d > android/app/upload-keystore.jks
  elif [ ! -f android/app/upload-keystore.jks ]; then
    keytool -genkey -v -keystore android/app/upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000 -storepass smartkitchen123 -keypass smartkitchen123 -dname "CN=KitchenOS, OU=KitchenOS, O=KitchenOS, L=City, S=State, C=US"
  fi
  echo "storePassword=smartkitchen123" > android/key.properties
  echo "keyPassword=smartkitchen123" >> android/key.properties
  echo "keyAlias=upload" >> android/key.properties
  echo "storeFile=upload-keystore.jks" >> android/key.properties
fi
```

---

## 4. Operational Setup Checklist

To ensure uninterrupted automated builds, verify the following configuration items:

### A. GitHub Repository Permissions
1. Navigate to: `https://github.com/krishna99-tech/SmartKitchen/settings/actions`
2. Scroll to **Workflow permissions**:
   - Select: **Read and write permissions**
   - Check: **Allow GitHub Actions to create and approve pull requests**
   - Click **Save**.

### B. GitHub Repository Secrets
Navigate to: `https://github.com/krishna99-tech/SmartKitchen/settings/secrets/actions`

| Secret Name | Purpose & Source Value |
| :--- | :--- |
| `KEYSTORE_BASE64` | Base64-encoded string of `upload-keystore.jks`. *(Already on your clipboard or generated via PowerShell `[Convert]::ToBase64String(...)`)* |
| `ENV_FILE` *(Optional)* | Full contents of production `.env` (contains AWS endpoints, Cognito User Pools, and DynamoDB identifiers). |
| `API_BASE_URL` *(Optional)* | Override URL for the AWS API Gateway backend. |
| `WEBSOCKET_URL` *(Optional)* | Override URL for the AWS IoT / WebSocket gateway. |

### C. Android Device Installation
* **First Time Installing Release APK:** Uninstall any existing debug version of KitchenOS from your phone first.
* **Subsequent Updates:** Once installed with the permanent keystore, all subsequent releases published from GitHub Actions will install directly over the existing app without uninstalling and without data loss.

---

## 5. Artifact Reference
The formal, publication-ready PDF version of this document has been compiled and saved to:
- **PDF Document:** [`KitchenOS_CI_CD_Workflow_and_Troubleshooting_Guide.pdf`](file:///C:/Users/vakav/.gemini/antigravity/brain/753efc10-faf1-4e20-b56b-02e03002735a/KitchenOS_CI_CD_Workflow_and_Troubleshooting_Guide.pdf)
