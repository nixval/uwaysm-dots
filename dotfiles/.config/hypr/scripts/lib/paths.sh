#!/usr/bin/env bash
# =============================================================================
# PATH CONFIGURATION
# =============================================================================
# Centralized path definitions for all scripts
# =============================================================================

HYPR_CFG="$HOME/.config/hypr"
HYPR_CONFIGS="$HYPR_CFG/configs"
HYPR_SCRIPTS="$HYPR_CFG/scripts"
HYPR_TUNE="$HYPR_CFG/tune"

# Tune subdirectories
HYPR_TUNE_STATE="$HYPR_TUNE/state"
HYPR_SHELL="$HYPR_TUNE/shell"
HYPR_STARTUP="$HYPR_TUNE/startup"
HYPR_PROFILES="$HYPR_TUNE/profiles"

# Legacy (for backward compatibility during migration)
HYPR_GEN="$HYPR_TUNE_STATE"  # Points to tune/state (old generated/)

