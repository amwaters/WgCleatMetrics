#!/usr/bin/env bash
set -euo pipefail

DIR="$(dirname "$(realpath "$0")")"
ENV_FILE="$DIR/environment.yaml"
CONDA_DIR="$DIR/.conda"
LAST_ENV_FILE="$CONDA_DIR/conda-meta/envhash.txt"

function print_help() {
    echo "Initialise, update, and activate the conda environment."
    echo "By default, the conda environment is only updated if the environment file has changed."
    echo "Call via 'source' to ensure the environment is activated in the current shell."
    echo ""
    echo "Usage: source $0 [--update] [--help]"
    echo "Options:"
    echo "  --no-activate   Do not activate the conda environment."
    echo "  --rebuild       Rebuild the conda environment from scratch."
    echo "  --update        Force update the conda environment."
    echo "  --help          Print this help message."
}

# Parse arguments.
ACTIVATE=true
REBUILD=false
UPDATE=false
for arg in "$@"; do
    case "$arg" in
        --rebuild)
            REBUILD=true
            shift
            ;;
        --update)
            UPDATE=true
            shift
            ;;
        --no-activate)
            ACTIVATE=false
            shift
            ;;
        --help)
            print_help
            exit 0
            ;;
        *)
            echo -e "\e[31mUnknown argument: $arg\e[0m"
            print_help
            exit 1
            ;;
    esac
done

# Get the old and new hashes.
ENV_HASH="$(md5sum "$ENV_FILE" | cut -d' ' -f1)"
LAST_ENV_HASH=
[ ! -f "$LAST_ENV_FILE" ] || {
    LAST_ENV_HASH="$(cat "$LAST_ENV_FILE")"
}

# Clear existing environment if --rebuild is specified.
if $REBUILD; then
    rm -rf "$CONDA_DIR"
    echo -e "\e[33mExisting conda environment removed for rebuild.\e[0m"
fi

# Create the environment if it doesn't exist.
FRESH=false
[ -d "$CONDA_DIR" ] || {
    conda env create --yes --file "$ENV_FILE" --prefix "$CONDA_DIR"
    echo -e "\e[32mConda environment created.\e[0m"
    echo "$ENV_HASH" > "$LAST_ENV_FILE"
    FRESH=true
}

# Update if necessary.
if ! $FRESH && ( $UPDATE || [ "$ENV_HASH" != "$LAST_ENV_HASH" ] ); then
    if [ "$ENV_HASH" != "$LAST_ENV_HASH" ]; then
        echo -e "\e[36mEnvironment file has changed. Updating conda environment.\e[0m"
    fi
    conda env update --file "$ENV_FILE" --prefix "$CONDA_DIR"
    echo -e "\e[32mConda environment updated.\e[0m"
    echo "$ENV_HASH" > "$LAST_ENV_FILE"
fi

# Activate the environment.
if $ACTIVATE; then
    eval "$(conda shell.bash hook)"
    conda activate "$CONDA_DIR"
    echo -e "\e[32mConda environment activated.\e[0m"
fi
