# Root of the RuneScape beta client cache (the folder containing the *.jcache files).
# Override by setting the RS_BETA_DIR environment variable.
#
# The defaults are the macOS client, the Windows client under WSL, and the Steam install (Linux).
RS_BETA_DIR := env_var_or_default("RS_BETA_DIR", if os() == "macos" {
  env_var("HOME") / "Jagex/RuneScape-BETA"
} else if os_family() == "windows" {
  "/mnt/c/ProgramData/Jagex/RuneScape-BETA"
} else {
  env_var("HOME") / ".local/share/Steam/steamapps/common/RuneScape/RuneScape"
})

DEV_PLUGINS := RS_BETA_DIR / "dev_plugins"

# Installs the plugin into the client's dev_plugins folder, replacing an existing install.
install environment="test": check-beta-dir (check-environment environment)
    #!/usr/bin/env bash
    set -euo pipefail

    TARGET="{{DEV_PLUGINS}}/cluetrainer"

    if [ -d "$TARGET" ]; then
      rm -rf "$TARGET"
    fi

    python scripts/preprocessor/preprocess.py \
      --input cluetrainer \
      --output "$TARGET" \
      ENVIRONMENT="{{environment}}"

# Replaces everything in the installed plugin except the resources folder, which is kept as is.
install-light environment="test": check-beta-dir (check-environment environment)
    #!/usr/bin/env bash
    set -euo pipefail

    TARGET="{{DEV_PLUGINS}}/cluetrainer"

    python scripts/preprocessor/preprocess.py \
      --input cluetrainer \
      --output "$TARGET" \
      --preserve "resources/prettymap" \
      ENVIRONMENT="{{environment}}"

package: (package_into "dist/cluetrainer")

package-zip environment="production": (package_into "dist/cluetrainer" environment)
    #!/usr/bin/env bash
    set -euo pipefail

    rm -f dist/cluetrainer.zip
    (
      cd dist/cluetrainer
      shopt -s dotglob nullglob
      zip -r ../cluetrainer.zip *
    )

[private]
package_into target environment="production": (check-environment environment)
    #!/usr/bin/env bash
    set -euo pipefail

    TARGET="{{target}}"

    # Run preprocessor in out-of-place mode to process cluetrainer
    python scripts/preprocessor/preprocess.py \
      --input cluetrainer \
      --output "$TARGET" \
      ENVIRONMENT="{{environment}}"

[private]
check-environment environment:
    #!/usr/bin/env bash
    case "{{environment}}" in
      production|test) ;;
      *)
        echo "Invalid environment '{{environment}}'; choose 'production' or 'test'." >&2
        exit 2
        ;;
    esac

[private]
check-beta-dir:
    #!/usr/bin/env bash
    if ! ls "{{RS_BETA_DIR}}"/*.jcache > /dev/null 2>&1; then
      echo "No RuneScape beta cache found at {{RS_BETA_DIR}}." >&2
      echo "Launch the beta client once, or set RS_BETA_DIR to the folder containing the *.jcache files." >&2
      exit 1
    fi

# Paths relative to the project root
CLOC_BLACKLIST := "^(./)?(cluetrainer/cluetrainer/data|cluetrainer/prettymap/data|cluetrainer/prettyui)(/|$)"

cloc:
    cloc cluetrainer --fullpath --not-match-d '{{CLOC_BLACKLIST}}' --by-file
