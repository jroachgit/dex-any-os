#!/usr/bin/env bash

script_dir=$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
hotkeys=(ralt lalt rctrl lctrl rsuper lsuper)
case "$(uname -s)" in
    Darwin)
        config_dir="$HOME/Library/Application Support/DeXAnyOS"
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
    local saved_preset saved_timeout saved_hotkey
    [[ -r $settings_file && -f $settings_file ]] || return 0
    {
        IFS= read -r saved_preset
        IFS= read -r saved_timeout
        IFS= read -r saved_hotkey
    } < "$settings_file"
    case $saved_preset in
        [1-9A]) default_preset=$saved_preset ;;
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
PRESETS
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
                    [1-9A]) save_settings "$answer" "$menu_timeout" "$mouse_hotkey" ;;
                    a) save_settings A "$menu_timeout" "$mouse_hotkey" ;;
                    [Bb]) ;;
                    *) printf 'Choose a preset from 1 to 9 or A.\n' ;;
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
    candidate=$(type -P scrcpy)
    if [[ -z $candidate && -x $script_dir/scrcpy/scrcpy ]]; then
        candidate="$script_dir/scrcpy/scrcpy"
    fi
    if [[ -z $candidate ]]; then
        printf 'scrcpy was not found. Install it on PATH or unpack the official release beside this script as scrcpy/scrcpy.\n%s\n' "$install_guide" >&2
        return 1
    fi
    if ! help=$("$candidate" --help); then
        printf 'Could not run scrcpy at %s. Check your installation.\n%s\n' "$candidate" "$install_guide" >&2
        return 1
    fi
    if [[ $help != *--new-display* || $help != *--keep-active* ]]; then
        printf 'Update scrcpy to a release with --new-display and --keep-active.\n%s\n' "$install_guide" >&2
        return 1
    fi
    scrcpy_path=$candidate
}

launch_preset() {
    local mode=$1 status
    local -a display_flags
    case $mode in
        1) display_flags=(--new-display=1920x1080/200) ;;
        2) display_flags=(--new-display=1920x1080/160) ;;
        3) display_flags=(--new-display=1920x1200/200) ;;
        4) display_flags=(--new-display=1920x1200/160) ;;
        5) display_flags=(--new-display=1920x1080/200 --no-vd-system-decorations) ;;
        6) display_flags=(--new-display=1920x1200/200 --no-vd-system-decorations) ;;
        7) display_flags=() ;;
        8) display_flags=(--new-display=2560x1440/240) ;;
        9) display_flags=(--new-display=3840x2160/320) ;;
        [Aa]) display_flags=(--new-display=1440x1080/200) ;;
    esac

    while true; do
        if [[ -n $scrcpy_path ]] || find_scrcpy; then
            "$scrcpy_path" "${display_flags[@]}" --mouse=uhid --keyboard=uhid \
                "--shortcut-mod=$mouse_hotkey" -b 25M -S --keep-active
            status=$?
            if (( status != 0 )); then
                printf 'scrcpy stopped with exit code %d. Check the USB connection and debugging authorization.\n' "$status" >&2
            fi
        fi
        while true; do
            read_choice '[R] Retry same mode  [M] Main menu  [E] Exit: ' || exit 0
            case $answer in
                [Rr]) break ;;
                [Mm]) return 0 ;;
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
    if [[ $menu_timeout == 0 ]]; then
        prompt='Select a mode: '
    else
        prompt="Select a mode (default $default_preset in $menu_timeout seconds): "
    fi
    read_choice "$prompt" "$menu_timeout" || exit 0
    case $answer in
        [1-9Aa]) launch_preset "$answer" ;;
        [Ss]) settings_menu || exit 0 ;;
        [Ee]) exit 0 ;;
        *) printf 'Choose a mode from the menu.\n' ;;
    esac
done
