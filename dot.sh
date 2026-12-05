#!/usr/bin/env bash
#
# dot.sh - Dotfiles management script for Linux / WSL.
#
# A simple automation tool to manage configuration files by creating
# symbolic links from .dotfiles/.config to the user's .config folder.
#
# Usage:
#   ./dot.sh link       # Create symlinks for all configs
#   ./dot.sh unlink     # Remove symlinks and restore backups
#   ./dot.sh unlink nvim zed  # Remove specific symlinks
#   ./dot.sh status     # Show current link status
#   ./dot.sh doctor     # Run diagnostics
#   ./dot.sh edit       # Open dotfiles in editor
#   ./dot.sh install    # Install required tools via package manager
#   ./dot.sh update-skills  # Update shared project skills
#   ./dot.sh help       # Show help message

set -euo pipefail

# Script configuration
VERSION="1.0.0"
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SOURCE="$DOTFILES_DIR/.config"
CONFIG_TARGET="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$DOTFILES_DIR/backups"
AGENTS_SOURCE="$CONFIG_SOURCE/.agents"
AGENTS_TARGET="$HOME/.agents"
CODEX_AGENTS_SOURCE="$AGENTS_SOURCE/AGENTS.md"
CODEX_AGENTS_TARGET="$HOME/.codex/AGENTS.md"
COPILOT_INSTRUCTIONS_SOURCE="$CODEX_AGENTS_SOURCE"
COPILOT_SKILLS_SOURCE="$AGENTS_SOURCE/skills"
CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CLAUDE_INSTRUCTIONS_TARGET="$CLAUDE_HOME/CLAUDE.md"
CLAUDE_SKILLS_TARGET="$CLAUDE_HOME/skills"

set_copilot_targets() {
    # Copilot uses XDG_CONFIG_HOME when set, otherwise the user home.
    local copilot_config_root="${XDG_CONFIG_HOME:-$HOME}"
    COPILOT_INSTRUCTIONS_TARGET="$copilot_config_root/.copilot/copilot-instructions.md"
    COPILOT_SKILLS_TARGET="$copilot_config_root/.copilot/skills"
}
set_copilot_targets

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

write_header()  { echo -e "\n${BLUE}==> $1${NC}"; }
write_success() { echo -e "${GREEN}[OK] $1${NC}"; }
write_error()   { echo -e "${RED}[X] $1${NC}"; }
write_warning() { echo -e "${YELLOW}[!] $1${NC}"; }
write_info()    { echo -e "${CYAN}[i] $1${NC}"; }

get_config_items() {
    if [[ ! -d "$CONFIG_SOURCE" ]]; then
        return
    fi
    find "$CONFIG_SOURCE" -mindepth 1 -maxdepth 1 -type d ! -iname '.agents' ! -iname '.copilot' ! -iname 'opencode' ! -iname 'powershell' ! -iname 'windows-terminal' ! -iname 'vscode' -printf '%f\n' | sort
}

config_in_list() {
    local candidate="$1"
    shift

    local item
    for item in "$@"; do
        if [[ "$item" == "$candidate" ]]; then
            return 0
        fi
    done

    return 1
}

get_selected_configs() {
    local -a requested_configs=("$@")
    local -a available_configs
    mapfile -t available_configs < <(get_config_items)

    if [[ ${#requested_configs[@]} -eq 0 ]]; then
        if [[ ${#available_configs[@]} -gt 0 ]]; then
            printf '%s\n' "${available_configs[@]}"
        fi
        return 0
    fi

    if [[ ${#available_configs[@]} -eq 0 ]]; then
        return 0
    fi

    local -A seen_configs=()
    local requested_config
    for requested_config in "${requested_configs[@]}"; do
        if ! config_in_list "$requested_config" "${available_configs[@]}"; then
            write_error "Unknown config: $requested_config" >&2
            write_info "Available configs: ${available_configs[*]}" >&2
            return 1
        fi

        if [[ -n "${seen_configs[$requested_config]:-}" ]]; then
            continue
        fi

        seen_configs[$requested_config]=1
        printf '%s\n' "$requested_config"
    done
}

get_path_basename() {
    local path="$1"
    printf '%s\n' "${path##*/}"
}

get_config_display_name() {
    local config="$1"
    printf '%s\n' "$config"
}

get_config_target_path() {
    local config="$1"
    printf '%s\n' "$CONFIG_TARGET/$config"
}

get_config_backup_name() {
    local config="$1"
    printf '%s\n' "$config"
}

get_config_legacy_target_paths() {
    return 0
}

get_config_legacy_backup_name() {
    local config="$1"
    local legacy_target="$2"
    local legacy_name
    legacy_name=$(get_path_basename "$legacy_target")

    printf '%s\n' "$legacy_name"
}

get_config_restore_candidates() {
    local config="$1"

    printf '%s\n' "$(get_config_backup_name "$config")"
}

ensure_xdg_config_home() {
    local desired_config_home="$HOME/.config"
    local profile_file="$HOME/.profile"
    local export_line='export XDG_CONFIG_HOME="$HOME/.config"'

    if [[ "${XDG_CONFIG_HOME:-}" == "$desired_config_home" ]]; then
        CONFIG_TARGET="$XDG_CONFIG_HOME"
        write_success "XDG_CONFIG_HOME already set: $XDG_CONFIG_HOME"
        return
    fi

    if [[ -f "$profile_file" ]] && grep -Fqx "$export_line" "$profile_file"; then
        write_success "XDG_CONFIG_HOME already configured in $profile_file"
    else
        printf '\n%s\n' "$export_line" >> "$profile_file"
        write_success "Configured XDG_CONFIG_HOME in $profile_file"
    fi

    export XDG_CONFIG_HOME="$desired_config_home"
    CONFIG_TARGET="$XDG_CONFIG_HOME"
}

is_symlink() {
    [[ -L "$1" ]]
}

# VS Code extension linking helpers
VSCODE_EXT_SOURCE="$CONFIG_SOURCE/vscode/extensions"
VSCODE_EXT_TARGET="$HOME/.vscode/extensions"

get_vscode_extensions() {
    if [[ ! -d "$VSCODE_EXT_SOURCE" ]]; then
        return
    fi
    find "$VSCODE_EXT_SOURCE" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort
}

# VS Code loads only the extensions listed in extensions.json, and it skips
# every "<id>-<version>" key in .obsolete. A symlinked folder alone is ignored.
# usage: vscode_registry register|unregister|status <ext>
# status exits 0 when the extension is registered, 1 when it is not.
vscode_registry() {
    if ! command -v python3 &>/dev/null; then
        write_error "python3 is required to register VS Code extensions"
        return 2
    fi

    python3 -I - "$1" "$VSCODE_EXT_TARGET" "$2" "$VSCODE_EXT_SOURCE/$2" <<'PY'
import json
import os
import sys

action, ext_dir, name, source = sys.argv[1:5]
with open(os.path.join(source, "package.json"), encoding="utf-8") as f:
    manifest = json.load(f)
ext_id = f"{manifest['publisher']}.{manifest['name']}".lower()
version = manifest["version"]
registry_path = os.path.join(ext_dir, "extensions.json")
obsolete_path = os.path.join(ext_dir, ".obsolete")


def load(path, empty):
    if not os.path.exists(path):
        return empty
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, separators=(",", ":"))


registry = load(registry_path, [])
others = [e for e in registry if e["identifier"]["id"] != ext_id]

if action == "status":
    sys.exit(0 if len(others) != len(registry) else 1)

if action == "register":
    others.append({
        "identifier": {"id": ext_id},
        "version": version,
        "location": {"$mid": 1, "path": os.path.join(ext_dir, name), "scheme": "file"},
        "relativeLocation": name,
    })
    obsolete = load(obsolete_path, {})
    if obsolete.pop(f"{ext_id}-{version}", None) is not None:
        save(obsolete_path, obsolete)

save(registry_path, others)
PY
}

do_link_vscode_extensions() {
    mapfile -t extensions < <(get_vscode_extensions)
    if [[ ${#extensions[@]} -eq 0 ]]; then
        return
    fi

    write_header "Linking VS Code extensions"
    mkdir -p "$VSCODE_EXT_TARGET"

    for ext in "${extensions[@]}"; do
        local source="$VSCODE_EXT_SOURCE/$ext"
        local target="$VSCODE_EXT_TARGET/$ext"

        if [[ -e "$target" || -L "$target" ]]; then
            if ! is_symlink "$target"; then
                write_warning "vscode/$ext exists and is not a symlink, skipping"
                continue
            fi
            if [[ "$(readlink -f "$target")" != "$(readlink -f "$source")" ]]; then
                rm -f "$target"
            fi
        fi

        if [[ -L "$target" ]]; then
            write_success "vscode/$ext already linked correctly"
        elif ln -s "$source" "$target" 2>/dev/null; then
            write_success "vscode/$ext linked: $target -> $source"
        else
            write_error "Failed to link vscode/$ext"
            continue
        fi

        if vscode_registry register "$ext"; then
            write_success "vscode/$ext registered in extensions.json"
        else
            write_error "Failed to register vscode/$ext in extensions.json"
        fi
    done

    write_info "Restart VS Code to load linked extensions"
}

do_unlink_vscode_extensions() {
    mapfile -t extensions < <(get_vscode_extensions)
    if [[ ${#extensions[@]} -eq 0 ]]; then
        return
    fi

    write_header "Removing VS Code extension symlinks"

    for ext in "${extensions[@]}"; do
        local target="$VSCODE_EXT_TARGET/$ext"

        if [[ -e "$target" || -L "$target" ]]; then
            if is_symlink "$target"; then
                rm -f "$target"
                vscode_registry unregister "$ext" || write_error "Failed to unregister vscode/$ext"
                write_success "Removed symlink: vscode/$ext"
            else
                write_warning "vscode/$ext is not a symlink, skipping"
            fi
        fi
    done
}

do_status_vscode_extensions() {
    mapfile -t extensions < <(get_vscode_extensions)
    if [[ ${#extensions[@]} -eq 0 ]]; then
        return
    fi

    for ext in "${extensions[@]}"; do
        local source="$VSCODE_EXT_SOURCE/$ext"
        local target="$VSCODE_EXT_TARGET/$ext"
        local status

        if [[ ! -e "$target" && ! -L "$target" ]]; then
            status="Not linked"
        elif is_symlink "$target"; then
            local link_target
            link_target=$(readlink -f "$target")
            local real_source
            real_source=$(readlink -f "$source")
            if [[ "$link_target" != "$real_source" ]]; then
                status="Wrong target"
            elif vscode_registry status "$ext"; then
                status="Linked"
            else
                status="Linked (not registered)"
            fi
        else
            status="Exists (not symlink)"
        fi

        printf "%-30s %s\n" "vscode/$ext" "$status"
    done
}

do_link_codex_skills() {
    local backup_path="$1"

    if [[ ! -d "$AGENTS_SOURCE" ]]; then
        return
    fi

    write_header "Linking shared agent configuration"

    if [[ -e "$AGENTS_TARGET" || -L "$AGENTS_TARGET" ]]; then
        if is_symlink "$AGENTS_TARGET"; then
            local existing_link
            existing_link=$(readlink -f "$AGENTS_TARGET")
            local real_source
            real_source=$(readlink -f "$AGENTS_SOURCE")
            if [[ "$existing_link" == "$real_source" ]]; then
                write_success "agents already linked correctly"
            else
                rm -f "$AGENTS_TARGET"
            fi
        else
            mkdir -p "$backup_path"
            write_warning "Backing up existing agents to $backup_path/agents"
            mv "$AGENTS_TARGET" "$backup_path/agents"
        fi
    fi

    if [[ ! -e "$AGENTS_TARGET" && ! -L "$AGENTS_TARGET" ]]; then
        mkdir -p "$(dirname "$AGENTS_TARGET")"
        if ln -s "$AGENTS_SOURCE" "$AGENTS_TARGET" 2>/dev/null; then
            write_success "agents linked: $AGENTS_TARGET -> $AGENTS_SOURCE"
        else
            write_error "Failed to link agents"
        fi
    fi

    if [[ -e "$CODEX_AGENTS_TARGET" || -L "$CODEX_AGENTS_TARGET" ]]; then
        if is_symlink "$CODEX_AGENTS_TARGET"; then
            local existing_codex_link
            existing_codex_link=$(readlink -f "$CODEX_AGENTS_TARGET")
            local real_codex_source
            real_codex_source=$(readlink -f "$CODEX_AGENTS_SOURCE")
            if [[ "$existing_codex_link" == "$real_codex_source" ]]; then
                write_success "Codex AGENTS.md already linked correctly"
            else
                rm -f "$CODEX_AGENTS_TARGET"
            fi
        else
            mkdir -p "$backup_path"
            write_warning "Backing up existing Codex AGENTS.md to $backup_path/codex-AGENTS.md"
            mv "$CODEX_AGENTS_TARGET" "$backup_path/codex-AGENTS.md"
        fi
    fi

    if [[ ! -e "$CODEX_AGENTS_TARGET" && ! -L "$CODEX_AGENTS_TARGET" ]]; then
        mkdir -p "$(dirname "$CODEX_AGENTS_TARGET")"
        if ln -s "$CODEX_AGENTS_SOURCE" "$CODEX_AGENTS_TARGET" 2>/dev/null; then
            write_success "Codex AGENTS.md linked: $CODEX_AGENTS_TARGET -> $CODEX_AGENTS_SOURCE"
        else
            write_error "Failed to link Codex AGENTS.md"
        fi
    fi

    local copilot_target_parent
    copilot_target_parent=$(dirname "$COPILOT_INSTRUCTIONS_TARGET")
    local legacy_copilot_source="$CONFIG_SOURCE/.copilot"
    if is_symlink "$copilot_target_parent"; then
        local existing_copilot_home_link
        existing_copilot_home_link=$(readlink -f "$copilot_target_parent")
        local real_legacy_copilot_source
        real_legacy_copilot_source=$(readlink -f "$legacy_copilot_source")
        if [[ "$existing_copilot_home_link" != "$real_legacy_copilot_source" ]]; then
            write_error "Copilot home points to an unexpected location: $existing_copilot_home_link"
            return 1
        fi

        rm "$copilot_target_parent"
        mkdir -p "$copilot_target_parent"
        write_success "Migrated legacy Copilot directory symlink"
    fi

    if [[ -e "$COPILOT_INSTRUCTIONS_TARGET" || -L "$COPILOT_INSTRUCTIONS_TARGET" ]]; then
        if is_symlink "$COPILOT_INSTRUCTIONS_TARGET"; then
            local existing_copilot_link
            existing_copilot_link=$(readlink -f "$COPILOT_INSTRUCTIONS_TARGET")
            local real_copilot_source
            real_copilot_source=$(readlink -f "$COPILOT_INSTRUCTIONS_SOURCE")
            if [[ "$existing_copilot_link" == "$real_copilot_source" ]]; then
                write_success "Copilot instructions already linked correctly"
            else
                rm -f "$COPILOT_INSTRUCTIONS_TARGET"
            fi

        else
            mkdir -p "$backup_path"
            write_warning "Backing up existing Copilot instructions to $backup_path/copilot-instructions.md"
            mv "$COPILOT_INSTRUCTIONS_TARGET" "$backup_path/copilot-instructions.md"
        fi
    fi

    if [[ ! -e "$COPILOT_INSTRUCTIONS_TARGET" && ! -L "$COPILOT_INSTRUCTIONS_TARGET" ]]; then
        mkdir -p "$copilot_target_parent"
        if ln -s "$COPILOT_INSTRUCTIONS_SOURCE" "$COPILOT_INSTRUCTIONS_TARGET" 2>/dev/null; then
            write_success "Copilot instructions linked: $COPILOT_INSTRUCTIONS_TARGET -> $COPILOT_INSTRUCTIONS_SOURCE"
        else
            write_error "Failed to link Copilot instructions"
        fi
    fi

    if [[ ! -d "$COPILOT_SKILLS_SOURCE" ]]; then
        return
    fi

    if [[ -e "$COPILOT_SKILLS_TARGET" || -L "$COPILOT_SKILLS_TARGET" ]]; then
        if is_symlink "$COPILOT_SKILLS_TARGET"; then
            local existing_copilot_skills_link
            existing_copilot_skills_link=$(readlink -f "$COPILOT_SKILLS_TARGET")
            local real_copilot_skills_source
            real_copilot_skills_source=$(readlink -f "$COPILOT_SKILLS_SOURCE")
            if [[ "$existing_copilot_skills_link" == "$real_copilot_skills_source" ]]; then
                write_success "Copilot skills already linked correctly"
                return
            fi

            rm -f "$COPILOT_SKILLS_TARGET"
        else
            mkdir -p "$backup_path"
            write_warning "Backing up existing Copilot skills to $backup_path/copilot-skills"
            mv "$COPILOT_SKILLS_TARGET" "$backup_path/copilot-skills"
        fi
    fi

    mkdir -p "$(dirname "$COPILOT_SKILLS_TARGET")"
    if ln -s "$COPILOT_SKILLS_SOURCE" "$COPILOT_SKILLS_TARGET" 2>/dev/null; then
        write_success "Copilot skills linked: $COPILOT_SKILLS_TARGET -> $COPILOT_SKILLS_SOURCE"
    else
        write_error "Failed to link Copilot skills"
    fi
}

do_unlink_codex_skills() {
    local latest_backup="$1"

    if [[ -e "$AGENTS_TARGET" || -L "$AGENTS_TARGET" ]]; then
        if is_symlink "$AGENTS_TARGET"; then
            rm -f "$AGENTS_TARGET"
            write_success "Removed symlink: agents"

            if [[ -n "$latest_backup" && -e "$latest_backup/agents" ]]; then
                mv "$latest_backup/agents" "$AGENTS_TARGET"
                write_info "Restored backup for: agents"
            fi
        else
            write_warning "agents is not a symlink, skipping"
        fi
    fi

    if [[ -e "$CODEX_AGENTS_TARGET" || -L "$CODEX_AGENTS_TARGET" ]]; then
        if is_symlink "$CODEX_AGENTS_TARGET"; then
            rm -f "$CODEX_AGENTS_TARGET"
            write_success "Removed symlink: Codex AGENTS.md"

            if [[ -n "$latest_backup" && -e "$latest_backup/codex-AGENTS.md" ]]; then
                mv "$latest_backup/codex-AGENTS.md" "$CODEX_AGENTS_TARGET"
                write_info "Restored backup for: Codex AGENTS.md"
            fi
        else
            write_warning "Codex AGENTS.md is not a symlink, skipping"
        fi
    fi

    if [[ -e "$COPILOT_INSTRUCTIONS_TARGET" || -L "$COPILOT_INSTRUCTIONS_TARGET" ]]; then
        if is_symlink "$COPILOT_INSTRUCTIONS_TARGET"; then
            rm -f "$COPILOT_INSTRUCTIONS_TARGET"
            write_success "Removed symlink: Copilot instructions"

            if [[ -n "$latest_backup" && -e "$latest_backup/copilot-instructions.md" ]]; then
                mv "$latest_backup/copilot-instructions.md" "$COPILOT_INSTRUCTIONS_TARGET"
                write_info "Restored backup for: Copilot instructions"
            fi
        else
            write_warning "Copilot instructions are not a symlink, skipping"
        fi
    fi

    if [[ -e "$COPILOT_SKILLS_TARGET" || -L "$COPILOT_SKILLS_TARGET" ]]; then
        if is_symlink "$COPILOT_SKILLS_TARGET"; then
            rm -f "$COPILOT_SKILLS_TARGET"
            write_success "Removed symlink: Copilot skills"

            if [[ -n "$latest_backup" && -e "$latest_backup/copilot-skills" ]]; then
                mv "$latest_backup/copilot-skills" "$COPILOT_SKILLS_TARGET"
                write_info "Restored backup for: Copilot skills"
            fi
        else
            write_warning "Copilot skills are not a symlink, skipping"
        fi
    fi
}

do_status_codex_skills() {
    if [[ ! -d "$AGENTS_SOURCE" ]]; then
        return
    fi

    local status
    if [[ ! -e "$AGENTS_TARGET" && ! -L "$AGENTS_TARGET" ]]; then
        status="Not linked"
    elif is_symlink "$AGENTS_TARGET"; then
        local link_target
        link_target=$(readlink -f "$AGENTS_TARGET")
        local real_source
        real_source=$(readlink -f "$AGENTS_SOURCE")
        if [[ "$link_target" == "$real_source" ]]; then
            status="Linked"
        else
            status="Wrong target"
        fi
    else
        status="Exists (not symlink)"
    fi

    printf "%-30s %s\n" "agents" "$status"

    local codex_status
    if [[ ! -e "$CODEX_AGENTS_TARGET" && ! -L "$CODEX_AGENTS_TARGET" ]]; then
        codex_status="Not linked"
    elif is_symlink "$CODEX_AGENTS_TARGET"; then
        local codex_link_target
        codex_link_target=$(readlink -f "$CODEX_AGENTS_TARGET")
        local real_codex_source
        real_codex_source=$(readlink -f "$CODEX_AGENTS_SOURCE")
        if [[ "$codex_link_target" == "$real_codex_source" ]]; then
            codex_status="Linked"
        else
            codex_status="Wrong target"
        fi
    else
        codex_status="Exists (not symlink)"
    fi

    printf "%-30s %s\n" "codex/AGENTS.md" "$codex_status"

    local copilot_status
    if [[ ! -e "$COPILOT_INSTRUCTIONS_TARGET" && ! -L "$COPILOT_INSTRUCTIONS_TARGET" ]]; then
        copilot_status="Not linked"
    elif is_symlink "$COPILOT_INSTRUCTIONS_TARGET"; then
        local copilot_link_target
        copilot_link_target=$(readlink -f "$COPILOT_INSTRUCTIONS_TARGET")
        local real_copilot_source
        real_copilot_source=$(readlink -f "$COPILOT_INSTRUCTIONS_SOURCE")
        if [[ "$copilot_link_target" == "$real_copilot_source" ]]; then
            copilot_status="Linked"
        else
            copilot_status="Wrong target"
        fi
    else
        copilot_status="Exists (not symlink)"
    fi

    printf "%-30s %s\n" "copilot/instructions" "$copilot_status"

    local copilot_skills_status
    if [[ ! -e "$COPILOT_SKILLS_TARGET" && ! -L "$COPILOT_SKILLS_TARGET" ]]; then
        copilot_skills_status="Not linked"
    elif is_symlink "$COPILOT_SKILLS_TARGET"; then
        local copilot_skills_link_target
        copilot_skills_link_target=$(readlink -f "$COPILOT_SKILLS_TARGET")
        local real_copilot_skills_source
        real_copilot_skills_source=$(readlink -f "$COPILOT_SKILLS_SOURCE")
        if [[ "$copilot_skills_link_target" == "$real_copilot_skills_source" ]]; then
            copilot_skills_status="Linked"
        else
            copilot_skills_status="Wrong target"
        fi
    else
        copilot_skills_status="Exists (not symlink)"
    fi

    printf "%-30s %s\n" "copilot/skills" "$copilot_skills_status"
}

link_claude_path() {
    local source="$1" target="$2" backup_path="$3" backup_name="$4"
    if [[ -e "$target" || -L "$target" ]]; then
        if [[ -L "$target" ]]; then
            if [[ "$(readlink -f "$target")" == "$(readlink -f "$source")" ]]; then
                write_success "Claude $backup_name already linked correctly"
                return
            fi
            rm "$target"
        else
            mkdir -p "$backup_path"
            write_warning "Backing up existing Claude $backup_name to $backup_path/$backup_name"
            mv "$target" "$backup_path/$backup_name"
        fi
    fi
    mkdir -p "$(dirname "$target")"
    ln -s "$source" "$target"
    write_success "Claude $backup_name linked: $target -> $source"
}

do_link_claude() {
    local backup_path="$1"
    write_header "Linking Claude Code instructions and skills"
    link_claude_path "$CODEX_AGENTS_SOURCE" "$CLAUDE_INSTRUCTIONS_TARGET" "$backup_path" "claude-CLAUDE.md"
    mkdir -p "$CLAUDE_SKILLS_TARGET"
    local skill
    for skill in "$COPILOT_SKILLS_SOURCE"/*; do
        [[ -f "$skill/SKILL.md" ]] || continue
        link_claude_path "$skill" "$CLAUDE_SKILLS_TARGET/$(basename "$skill")" "$backup_path" "claude-skill-$(basename "$skill")"
    done
}

unlink_claude_path() {
    local source="$1" target="$2" backup_name="$3" latest_backup="$4"
    [[ -L "$target" ]] || return 0
    if [[ "$(readlink -f "$target")" != "$(readlink -f "$source")" ]]; then
        write_warning "Claude $backup_name points elsewhere, skipping"
        return 0
    fi
    rm "$target"
    write_success "Removed Claude link: $backup_name"
    if [[ -n "$latest_backup" && -e "$latest_backup/$backup_name" ]]; then
        mv "$latest_backup/$backup_name" "$target"
        write_info "Restored backup for Claude $backup_name"
    fi
}

do_unlink_claude() {
    local latest_backup="$1"
    unlink_claude_path "$CODEX_AGENTS_SOURCE" "$CLAUDE_INSTRUCTIONS_TARGET" "claude-CLAUDE.md" "$latest_backup"
    local skill
    for skill in "$COPILOT_SKILLS_SOURCE"/*; do
        [[ -f "$skill/SKILL.md" ]] || continue
        unlink_claude_path "$skill" "$CLAUDE_SKILLS_TARGET/$(basename "$skill")" "claude-skill-$(basename "$skill")" "$latest_backup"
    done
}

status_claude_path() {
    local name="$1" source="$2" target="$3" status
    if [[ ! -e "$target" && ! -L "$target" ]]; then
        status="Not linked"
    elif [[ -L "$target" ]]; then
        if [[ "$(readlink -f "$target")" == "$(readlink -f "$source")" ]]; then
            status="Linked"
        else
            status="Wrong target"
        fi
    else
        status="Exists (not symlink)"
    fi
    printf "%-30s %s\n" "$name" "$status"
}

do_status_claude() {
    status_claude_path "claude/CLAUDE.md" "$CODEX_AGENTS_SOURCE" "$CLAUDE_INSTRUCTIONS_TARGET"
    local skill
    for skill in "$COPILOT_SKILLS_SOURCE"/*; do
        [[ -f "$skill/SKILL.md" ]] || continue
        status_claude_path "claude/skills/$(basename "$skill")" "$skill" "$CLAUDE_SKILLS_TARGET/$(basename "$skill")"
    done
}

do_link() {
    write_header "Creating symlinks for dotfiles"
    ensure_xdg_config_home
    set_copilot_targets

    mapfile -t configs < <(get_config_items)
    if [[ ${#configs[@]} -eq 0 ]]; then
        write_warning "No configs found in $CONFIG_SOURCE"
        return
    fi

    # Ensure target directory exists
    mkdir -p "$CONFIG_TARGET"

    local timestamp
    timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_path="$BACKUP_DIR/$timestamp"
    local powershell_target="$CONFIG_TARGET/powershell"

    if [[ -L "$powershell_target" ]]; then
        rm -f "$powershell_target"
        write_info "Removed PowerShell symlink for Linux environment"
    fi

    for config in "${configs[@]}"; do
        local source="$CONFIG_SOURCE/$config"
        local display_name
        display_name=$(get_config_display_name "$config")
        local target
        target=$(get_config_target_path "$config")
        local backup_name
        backup_name=$(get_config_backup_name "$config")

        write_info "Processing: $display_name"

        while IFS= read -r legacy_target; do
            [[ -z "$legacy_target" ]] && continue

            if [[ "$legacy_target" == "$target" || ! -e "$legacy_target" && ! -L "$legacy_target" ]]; then
                continue
            fi

            if is_symlink "$legacy_target"; then
                rm -f "$legacy_target"
                write_info "Removed legacy target: $legacy_target"
                continue
            fi

            mkdir -p "$backup_path"
            local legacy_backup_name
            legacy_backup_name=$(get_config_legacy_backup_name "$config" "$legacy_target")
            local legacy_backup_target="$backup_path/$legacy_backup_name"

            write_warning "Backing up legacy $legacy_target to $legacy_backup_target"
            mv "$legacy_target" "$legacy_backup_target"
        done < <(get_config_legacy_target_paths "$config")

        if [[ -e "$target" || -L "$target" ]]; then
            if is_symlink "$target"; then
                local existing_link
                existing_link=$(readlink -f "$target")
                local real_source
                real_source=$(readlink -f "$source")
                if [[ "$existing_link" == "$real_source" ]]; then
                    write_success "$display_name already linked correctly"
                    continue
                fi
                rm -f "$target"
            else
                # Backup existing config
                mkdir -p "$backup_path"
                write_warning "Backing up existing $display_name to $backup_path"
                mv "$target" "$backup_path/$backup_name"
            fi
        fi

        # Create symlink
        mkdir -p "$(dirname "$target")"
        if ln -s "$source" "$target" 2>/dev/null; then
            write_success "$display_name linked: $target -> $source"
        else
            write_error "Failed to link $display_name"
        fi
    done

    do_link_codex_skills "$backup_path"
    do_link_claude "$backup_path"
    do_link_vscode_extensions

    write_header "Linking complete!"
}

do_unlink() {
    write_header "Removing symlinks"

    local selected_configs=""
    local -a configs
    selected_configs=$(get_selected_configs "$@") || return 1
    if [[ -n "$selected_configs" ]]; then
        mapfile -t configs <<< "$selected_configs"
    fi
    if [[ ${#configs[@]} -eq 0 ]]; then
        write_warning "No configs found in $CONFIG_SOURCE"
        return
    fi

    local latest_backup=""
    if [[ -d "$BACKUP_DIR" ]]; then
        latest_backup=$(find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d | sort -r | head -n1)
    fi

    for config in "${configs[@]}"; do
        local display_name
        display_name=$(get_config_display_name "$config")
        local target
        target=$(get_config_target_path "$config")

        while IFS= read -r legacy_target; do
            [[ -z "$legacy_target" ]] && continue

            if [[ ! -e "$legacy_target" && ! -L "$legacy_target" ]]; then
                continue
            fi

            if is_symlink "$legacy_target"; then
                rm -f "$legacy_target"
                write_info "Removed legacy symlink: $legacy_target"
            else
                write_warning "Legacy target exists and was left untouched: $legacy_target"
            fi
        done < <(get_config_legacy_target_paths "$config")

        if [[ -e "$target" || -L "$target" ]]; then
            if is_symlink "$target"; then
                rm -f "$target"
                write_success "Removed symlink: $display_name"

                # Restore backup if available
                if [[ -n "$latest_backup" ]]; then
                    local backup_source=""
                    local backup_name
                    while IFS= read -r backup_name; do
                        [[ -z "$backup_name" ]] && continue

                        if [[ -e "$latest_backup/$backup_name" || -L "$latest_backup/$backup_name" ]]; then
                            backup_source="$latest_backup/$backup_name"
                            break
                        fi
                    done < <(get_config_restore_candidates "$config")

                    if [[ -n "$backup_source" ]]; then
                        mv "$backup_source" "$target"
                        write_info "Restored backup for: $display_name"
                    fi
                fi
            else
                write_warning "$display_name is not a symlink, skipping"
            fi
        fi
    done

    do_unlink_codex_skills "$latest_backup"
    do_unlink_claude "$latest_backup"
    do_unlink_vscode_extensions

    write_header "Unlink complete!"
}

do_status() {
    write_header "Dotfiles Status"

    echo ""
    echo "Source: $CONFIG_SOURCE"
    echo "Target: $CONFIG_TARGET"
    echo ""

    printf "%-30s %s\n" "CONFIG" "STATUS"
    printf "%-30s %s\n" "------" "------"

    mapfile -t configs < <(get_config_items)
    for config in "${configs[@]}"; do
        local display_name
        display_name=$(get_config_display_name "$config")
        local target
        target=$(get_config_target_path "$config")
        local source="$CONFIG_SOURCE/$config"
        local status

        if [[ ! -e "$target" && ! -L "$target" ]]; then
            status="Not linked"

            while IFS= read -r legacy_target; do
                [[ -z "$legacy_target" ]] && continue

                if [[ ! -e "$legacy_target" && ! -L "$legacy_target" ]]; then
                    continue
                fi

                if is_symlink "$legacy_target"; then
                    status="Legacy path linked"
                else
                    status="Legacy path exists"
                fi
                break
            done < <(get_config_legacy_target_paths "$config")
        elif is_symlink "$target"; then
            local link_target
            link_target=$(readlink -f "$target")
            local real_source
            real_source=$(readlink -f "$source")
            if [[ "$link_target" == "$real_source" ]]; then
                status="Linked"
            else
                status="Wrong target"
            fi
        else
            status="Exists (not symlink)"
        fi

        printf "%-30s %s\n" "$display_name" "$status"
    done

    do_status_vscode_extensions
    do_status_codex_skills
    do_status_claude

    echo ""
}

do_doctor() {
    write_header "Running diagnostics"

    local issues=0

    # Check if running as root (not required on Linux, but noted)
    if [[ $EUID -eq 0 ]]; then
        write_warning "Running as root (not required for symlinks on Linux)"
    else
        write_success "Running as regular user (symlinks work without root)"
    fi

    # Check dotfiles directory
    if [[ -d "$CONFIG_SOURCE" ]]; then
        local count
        count=$(get_config_items | wc -l)
        write_success "Config source exists: $count configs found"
    else
        write_error "Config source not found: $CONFIG_SOURCE"
        ((issues++))
    fi

    # Check target directory
    if [[ -d "$CONFIG_TARGET" ]]; then
        write_success "Config target exists: $CONFIG_TARGET"
    else
        write_info "Config target will be created: $CONFIG_TARGET"
    fi

    # Check backups
    if [[ -d "$BACKUP_DIR" ]]; then
        local backup_count
        backup_count=$(find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)
        write_success "Backup directory exists: $backup_count backups"
    else
        write_info "No backups yet"
    fi

    # Check common tools
    for tool in git nvim code; do
        if command -v "$tool" &>/dev/null; then
            write_success "$tool is installed"
        else
            write_info "$tool not found (optional)"
        fi
    done

    if [[ $issues -eq 0 ]]; then
        write_header "All checks passed!"
    else
        write_header "Found $issues issue(s)"
    fi
}

do_edit() {
    write_header "Opening dotfiles in editor"

    local editor=""
    if [[ -n "${EDITOR:-}" ]]; then
        editor="$EDITOR"
    elif command -v code &>/dev/null; then
        editor="code"
    elif command -v nvim &>/dev/null; then
        editor="nvim"
    elif command -v vim &>/dev/null; then
        editor="vim"
    elif command -v nano &>/dev/null; then
        editor="nano"
    fi

    if [[ -n "$editor" ]]; then
        write_info "Opening with: $editor"
        "$editor" "$DOTFILES_DIR"
    else
        write_error "No editor found"
    fi
}

do_install() {
    write_header "Installing required tools"

    local pkg_manager=""
    if command -v apt-get &>/dev/null; then
        pkg_manager="apt"
    elif command -v dnf &>/dev/null; then
        pkg_manager="dnf"
    elif command -v pacman &>/dev/null; then
        pkg_manager="pacman"
    elif command -v brew &>/dev/null; then
        pkg_manager="brew"
    fi

    if [[ -z "$pkg_manager" ]]; then
        write_error "No supported package manager found (apt, dnf, pacman, brew)."
        return 1
    fi

    write_info "Detected package manager: $pkg_manager"

    declare -A tools=(
        [wezterm]="wezterm"
        [nvim]="neovim"
    )

    for tool in "${!tools[@]}"; do
        write_info "Checking: $tool"

        if command -v "$tool" &>/dev/null; then
            write_success "$tool is already installed"
        else
            local pkg="${tools[$tool]}"
            write_info "Installing $tool..."
            case "$pkg_manager" in
                apt)
                    if [[ "$tool" == "wezterm" ]]; then
                        write_warning "wezterm requires manual installation on apt-based systems."
                        write_info "See: https://wezfurlong.org/wezterm/install/linux.html"
                        continue
                    fi
                    sudo apt-get install -y "$pkg"
                    ;;
                dnf)
                    if [[ "$tool" == "wezterm" ]]; then
                        sudo dnf copr enable -y wezfurlong/wezterm-nightly
                        sudo dnf install -y wezterm
                    else
                        sudo dnf install -y "$pkg"
                    fi
                    ;;
                pacman)
                    if [[ "$tool" == "wezterm" ]]; then
                        pkg="wezterm"
                    fi
                    sudo pacman -S --noconfirm "$pkg"
                    ;;
                brew)
                    if [[ "$tool" == "wezterm" ]]; then
                        pkg="wezterm"
                    fi
                    brew install "$pkg"
                    ;;
            esac

            if command -v "$tool" &>/dev/null; then
                write_success "$tool installed successfully"
            else
                write_error "Failed to install $tool"
            fi
        fi
    done

    write_header "Installation complete!"
    write_info "You may need to restart your terminal for PATH changes to take effect."
}

do_update_skills() {
    write_header "Updating project skills"

    if ! command -v node &>/dev/null || ! command -v npx &>/dev/null; then
        write_error "node and npx are required"
        return 1
    fi

    if ! node "$DOTFILES_DIR/scripts/update-project-skills.mjs"; then
        write_error "Failed to update project skills"
        return 1
    fi

    write_success "Shared project skills updated"
}

do_setup() {
    write_header "Running full setup (install + link)"
    do_install
    do_link
    write_header "Setup complete!"
}

show_help() {
    cat <<EOF

  dot.sh - Dotfiles Management for Linux / WSL
  Version: $VERSION

  USAGE:
    ./dot.sh <command> [config ...]

  COMMANDS:
    link      Create symbolic links from .dotfiles to .config
    unlink    Remove symlinks and restore backups (optionally selected configs)
    status    Show current link status for all configs
    doctor    Run diagnostics and check installation
    edit      Open dotfiles directory in editor
    setup     Install required tools and create symlinks
    install   Install required tools (wezterm, nvim) via package manager
    update-skills  Update shared project skills
    help      Show this help message

  EXAMPLES:
    ./dot.sh link       # Link all configs
    ./dot.sh unlink     # Unlink all configs
    ./dot.sh unlink nvim zed  # Unlink selected configs
    ./dot.sh status     # Check what's linked
    ./dot.sh doctor     # Run health checks
    ./dot.sh setup      # Install tools and link configs
    ./dot.sh install    # Install wezterm and nvim
    ./dot.sh update-skills  # Update project skills only

EOF
}

# Main execution
command="${1:-help}"
if [[ $# -gt 0 ]]; then
    shift
fi

if [[ $# -gt 0 && "$command" != "unlink" ]]; then
    write_warning "Ignoring extra arguments; only unlink accepts config names"
fi

case "$command" in
    link)        do_link ;;
    unlink)      do_unlink "$@" ;;
    status)      do_status ;;
    doctor)      do_doctor ;;
    edit)        do_edit ;;
    install)     do_install ;;
    update-skills) do_update_skills ;;
    setup)       do_setup ;;
    help)        show_help ;;
    *)
        write_error "Unknown command: $command"
        show_help
        exit 1
        ;;
esac
