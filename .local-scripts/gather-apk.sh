#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Lead Architect: Sami Slman Toura (Toura Sami / QOSAMI_CORE) <TOURASAMI@quantum.os>
# Master GPG: 58EE938073BBC7C0713ECEE506356D4949209FFD
set -Eeuo pipefail

REPORT_OUT="${1:-./QOSAMI_SBOM_REPORT_$(date -u +%Y%m%d_%H%M%S).md}"

{
echo "# QOSAMI-TouraCore Sovereign System & Package Manifest (SBOM)"
echo "- **Lead Architect & Owner:** Sami Slman Toura (247TaxiDriver / QOSAMI_CORE)"
echo "- **Domain & Contact:** qosamicore.io | TOURASAMI@quantum.os"
echo "- **Master GPG Key:** \`58EE938073BBC7C0713ECEE506356D4949209FFD\`"
echo "- **License:** GPL-3.0-or-later"
echo "- **Hostname & Kernel:** \`\((hostname)\` (\`\)(uname -srmo)\`)"
echo "- **Generated (UTC):** \$(date -u +"%Y-%m-%d %H:%M:%S UTC")"

# 1. תמיכה במערכות Alpine Linux (apk) - עם פענוח נקי ללא כותרות מיותרות
if command -v apk >/dev/null 2>&1; then
    mapfile -t packages < <(apk --no-network info 2>/dev/null | grep -v '^\.' | sort)
    if [ "\${#packages[@]}" -gt 0 ]; then
        echo -e "\n## \`apk\` (Alpine Packages: \${#packages[@]})"
        for pkg in "\${packages[@]}"; do
            echo -e "\n### \`apk\` package: \`\$pkg\`"
            echo '```yaml'
            apk --no-network info --description --license --size --webpage "$pkg" 2>/dev/null | \
                awk -v p="$pkg" '
                BEGIN { section="meta" }
                $0 ~ "^"p".*description:$" { section="description"; next }
                $0 ~ "^"p".*webpage:$"     { section="webpage"; next }
                $0 ~ "^"p".*installed size:$" { section="size"; next }
                $0 ~ "^"p".*license:$"     { section="license"; next }
                NF > 0 { printf "%s: %s\n", section, $0 }
                '
            echo '```'
        done
    fi
fi

# 2. תמיכה במערכות Ubuntu / Debian (QOSamiNavOS & OCI Ubuntu Nodes)
if command -v dpkg-query >/dev/null 2>&1; then
    mapfile -t deb_pkgs < <(dpkg-query -W -f='\${Package}\n' | sort)
    echo -e "\n## \`dpkg / apt\` (Debian/Ubuntu Packages: \${#deb_pkgs[@]})"
    echo "| Package | Version | Architecture | Size (KB) | Description |"
    echo "| :--- | :--- | :--- | :--- | :--- |"
    dpkg-query -W -f='| `${Package}` | `${Version}` | ${Architecture} | ${Installed-Size} | ${binary:Summary} |\n' | sort
fi

# 3. תמיכה במערכות Oracle Linux / RHEL / Fedora (Oracle Cloud Shell)
if command -v rpm >/dev/null 2>&1; then
    mapfile -t rpm_pkgs < <(rpm -qa --qf '%{NAME}\n' | sort -u)
    echo -e "\n## \`rpm / dnf\` (Enterprise Linux Packages: \${#rpm_pkgs[@]})"
    echo "| Package | Version | License | Size (Bytes) | Summary |"
    echo "| :--- | :--- | :--- | :--- | :--- |"
    rpm -qa --qf '| `%{NAME}` | `%{VERSION}-%{RELEASE}` | %{LICENSE} | %{SIZE} | %{SUMMARY} |\n' | sort
fi

# 4. תמיכה במודולים של Python, PHP ו-Node (אם מותקנים בסביבה)
if command -v python3 >/dev/null 2>&1; then
    echo -e "\n## Python Runtime Packages"
    echo '```text'
    python3 -m pip list --format=columns 2>/dev/null || echo "pip not active in system scope"
    echo '```'
fi

} | tee "$REPORT_OUT"

# חתימה קריפטוגרפית (SHA-256 + GPG אם המפתח זמין)
sha256sum "$REPORT_OUT" > "${REPORT_OUT}.sha256"
echo -e "\n[SEALED] SHA-256 Digest saved to: ${REPORT_OUT}.sha256"

if command -v gpg >/dev/null 2>&1 && gpg --list-secret-keys 06356D4949209FFD >/dev/null 2>&1; then
    gpg --batch --yes --default-key 06356D4949209FFD --clearsign --output "${REPORT_OUT}.asc" "$REPORT_OUT"
    echo "[GPG SIGNED] Cryptographically signed manifest saved to: ${REPORT_OUT}.asc"
fi
