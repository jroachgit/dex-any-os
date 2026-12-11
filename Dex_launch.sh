#!/usr/bin/env bash

# Edit these values to configure preset X.
custom_resolution=1920x1080
custom_dpi=160
custom_bitrate=15M

script_dir=$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
hotkeys=(ralt lalt rctrl lctrl rsuper lsuper)
legacy_settings_file=
case "$(uname -s)" in
    Darwin)
        config_dir="$HOME/Library/Application Support/dex-any-os"
        legacy_settings_file="$HOME/Library/Application Support/DeXAnyOS/settings.txt"
        default_hotkey=lctrl
        hotkey_labels=('Right Option' 'Left Option' 'Right Control' 'Left Control' 'Right Command' 'Left Command')
        install_guide=https://github.com/Genymobile/scrcpy/blob/master/doc/macos.md
        ;;
    Linux)
        config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/dex-any-os"
        default_hotkey=ralt
        hotkey_labels=('Right Alt' 'Left Alt' 'Right Ctrl' 'Left Ctrl' 'Right Super' 'Left Super')
        install_guide=https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md
        ;;
    *)
        printf 'Run this shell launcher on macOS or Linux. On Windows, use Dex_launch.bat.\n' >&2
        exit 1
        ;;
esac

settings_file="$config_dir/settings.txt"
default_preset=2
menu_timeout=3
returned_from_launch=false
mouse_hotkey=$default_hotkey
scrcpy_path=

hotkey_label() {
    local index
    for index in "${!hotkeys[@]}"; do
        if [[ $1 == "${hotkeys[index]}" ]]; then
            printf '%s' "${hotkey_labels[index]}"
            return 0
        fi
    done
    return 1
}

valid_timeout() {
    local pattern='^(0|[1-9][0-9]{0,2})$'
    [[ $1 =~ $pattern ]]
}

load_settings() {
    local saved_preset saved_timeout saved_hotkey source_file=$settings_file
    if [[ ! -e $source_file && -n $legacy_settings_file ]]; then
        source_file=$legacy_settings_file
    fi
    [[ -r $source_file && -f $source_file ]] || return 0
    {
        IFS= read -r saved_preset
        IFS= read -r saved_timeout
        IFS= read -r saved_hotkey
    } < "$source_file"
    case $saved_preset in
        [1-9ACFGX]) default_preset=$saved_preset ;;
    esac
    if valid_timeout "$saved_timeout"; then
        menu_timeout=$saved_timeout
    fi
    if hotkey_label "$saved_hotkey" >/dev/null; then
        mouse_hotkey=$saved_hotkey
    fi
}

save_settings() {
    local temp_file
    if ! mkdir -p -- "$config_dir" || [[ -d $settings_file ]] ||
       ! temp_file=$(mktemp "$config_dir/.settings.XXXXXXXX"); then
        printf 'Could not save settings to %s.\n' "$settings_file" >&2
        return 1
    fi
    if ! printf '%s\n' "$1" "$2" "$3" > "$temp_file" ||
       ! mv -f -- "$temp_file" "$settings_file"; then
        rm -f -- "$temp_file"
        printf 'Could not save settings to %s.\n' "$settings_file" >&2
        return 1
    fi
    default_preset=$1
    menu_timeout=$2
    mouse_hotkey=$3
}

show_presets() {
    cat <<'PRESETS'
  1. DeX          1920x1080 / 200 DPI  - Full HD
  2. DeX          1920x1080 / 160 DPI  - Full HD, compact
  3. DeX          1920x1200 / 200 DPI  - 16:10
  4. DeX          1920x1200 / 160 DPI  - 16:10, compact
  5. No system UI 1920x1080 / 200 DPI  - Full HD
  6. No system UI 1920x1200 / 200 DPI  - 16:10
  7. Mirror phone screen
  8. DeX          2560x1440 / 240 DPI  - QHD (1440p)
  9. DeX          3840x2160 / 320 DPI  - 4K UHD
  A. DeX          1440x1080 / 200 DPI  - 4:3 at 1080 pixels high
  C. DeX          1920x1080 / 160 DPI  - 15 Mbps video
  F. DeX          1920x1080 / 160 DPI  - 10 Mbps video
  G. DeX          1920x1080 / 160 DPI  - 5 Mbps video
PRESETS
    printf '  X. Custom DeX   %s / %s DPI  - %s video bitrate\n' \
        "$custom_resolution" "$custom_dpi" "$custom_bitrate"
}

read_choice() {
    local seconds=${2:-0} status=0
    unset answer
    printf '%s' "$1"
    if [[ $seconds == 0 ]]; then
        IFS= read -r -s -n 1 answer || status=$?
    else
        IFS= read -r -s -n 1 -t "$seconds" answer || status=$?
    fi
    printf '\n'
    # Bash 3.2 returns 1 on timeout and leaves the variable unset. On EOF it sets it empty.
    if [[ $seconds != 0 ]] && { (( status > 128 )) || [[ $status == 1 && ! ${answer+x} ]]; }; then
        answer=$default_preset
        return 0
    fi
    return "$status"
}

choose_hotkey() {
    local index
    for index in "${!hotkeys[@]}"; do
        printf '  %d. %s\n' "$((index + 1))" "${hotkey_labels[index]}"
    done
    printf '  B. Back to settings\n'
    read_choice 'Choose the mouse-release key: ' || return 1
    case $answer in
        [1-6]) save_settings "$default_preset" "$menu_timeout" "${hotkeys[answer - 1]}" ;;
        [Bb]) ;;
        *) printf 'Choose a key from 1 to 6.\n' ;;
    esac
    return 0
}

settings_menu() {
    local new_timeout
    while true; do
        printf '\nLauncher settings\n'
        printf '  D. Change default mode (current: %s)\n' "$default_preset"
        printf '  T. Change timeout in seconds (current: %s, 0 means wait)\n' "$menu_timeout"
        printf '  K. Change mouse-release key (current: %s)\n' "$(hotkey_label "$mouse_hotkey")"
        printf '  R. Restore defaults\n  B. Back to main menu\n'
        read_choice 'Select a setting: ' || return 1
        case $answer in
            [Dd])
                show_presets
                printf '  B. Back to settings\n'
                read_choice 'Select the default: ' || return 1
                case $answer in
                    [1-9ACFGX]) save_settings "$answer" "$menu_timeout" "$mouse_hotkey" ;;
                    [acfgx]) save_settings "$(printf '%s' "$answer" | tr 'acfgx' 'ACFGX')" "$menu_timeout" "$mouse_hotkey" ;;
                    [Bb]) ;;
                    *) printf 'Choose a preset from the list.\n' ;;
                esac
                ;;
            [Tt])
                while true; do
                    printf 'Seconds (0-999, 0 waits indefinitely, Enter cancels): '
                    IFS= read -r new_timeout || return 1
                    [[ -n $new_timeout ]] || break
                    if valid_timeout "$new_timeout"; then
                        save_settings "$default_preset" "$new_timeout" "$mouse_hotkey"
                        break
                    fi
                    printf 'Enter a whole number from 0 to 999 without leading zeros.\n'
                done
                ;;
            [Kk]) choose_hotkey || return 1 ;;
            [Rr]) save_settings 2 3 "$default_hotkey" ;;
            [Bb]) return 0 ;;
            *) printf 'Choose a setting from the menu.\n' ;;
        esac
    done
}

find_scrcpy() {
    local candidate help
    for candidate in "$(type -P scrcpy)" "$script_dir/scrcpy/scrcpy"; do
        [[ -x $candidate ]] || continue
        help=$("$candidate" --help 2>/dev/null) || continue
        if [[ $help == *--new-display* && $help == *--keep-active* ]]; then
            scrcpy_path=$candidate
            return 0
        fi
    done
    printf 'Install scrcpy 4.0 or newer on PATH, or unpack the official release beside this script as scrcpy/scrcpy.\n%s\n' "$install_guide" >&2
    return 1
}

launch_preset() {
    local mode=$1 status video_bitrate=25M
    local -a display_flags
    case $mode in
        1) display_flags=(--new-display=1920x1080/200) ;;
        2|[CcFfGg]) display_flags=(--new-display=1920x1080/160) ;;
        3) display_flags=(--new-display=1920x1200/200) ;;
        4) display_flags=(--new-display=1920x1200/160) ;;
        5) display_flags=(--new-display=1920x1080/200 --no-vd-system-decorations) ;;
        6) display_flags=(--new-display=1920x1200/200 --no-vd-system-decorations) ;;
        7) display_flags=() ;;
        8) display_flags=(--new-display=2560x1440/240) ;;
        9) display_flags=(--new-display=3840x2160/320) ;;
        [Aa]) display_flags=(--new-display=1440x1080/200) ;;
        [Xx]) display_flags=("--new-display=$custom_resolution/$custom_dpi") ;;
    esac
    case $mode in
        [Cc]) video_bitrate=15M ;;
        [Ff]) video_bitrate=10M ;;
        [Gg]) video_bitrate=5M ;;
        [Xx]) video_bitrate=$custom_bitrate ;;
    esac

    while true; do
        if [[ -n $scrcpy_path ]] || find_scrcpy; then
            "$scrcpy_path" "${display_flags[@]}" --mouse=uhid --keyboard=uhid \
                "--shortcut-mod=$mouse_hotkey" -b "$video_bitrate" -S --keep-active
            status=$?
            if (( status != 0 )); then
                printf 'scrcpy stopped with exit code %d. Check the USB connection and debugging authorization.\n' "$status" >&2
            fi
        fi
        while true; do
            read_choice '[R] Retry same mode  [M] Main menu  [E] Exit: ' || exit 0
            case $answer in
                [Rr]) break ;;
                [Mm]) returned_from_launch=true; return 0 ;;
                [Ee]) exit 0 ;;
            esac
        done
    done
}

load_settings
while true; do
    shortcut_label=$(hotkey_label "$mouse_hotkey")
    printf '\nDeX Any OS\nTap %s to release the mouse. Click scrcpy to capture it again.\n' "$shortcut_label"
    printf '%s + F toggles fullscreen. %s + S opens the Android app switcher.\n\n' "$shortcut_label" "$shortcut_label"
    show_presets
    printf '  S. Settings\n  E. Exit\n\n'
    active_timeout=$menu_timeout
    if [[ $returned_from_launch == true ]]; then
        active_timeout=0
    fi
    if [[ $active_timeout == 0 ]]; then
        prompt='Select a mode: '
    else
        prompt="Select a mode (default $default_preset in $active_timeout seconds): "
    fi
    read_choice "$prompt" "$active_timeout" || exit 0
    case $answer in
        [1-9AaCcFfGgXx]) launch_preset "$answer" ;;
        [Ss]) settings_menu || exit 0 ;;
        [Ee]) exit 0 ;;
        *) printf 'Choose a mode from the menu.\n' ;;
    esac
done
