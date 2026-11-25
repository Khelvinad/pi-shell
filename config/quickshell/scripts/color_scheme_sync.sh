#!/bin/bash
# Syncs dark/light to gsettings color-scheme (portal) and the GTK3/4 theme variant. Usage: dark|light
mode="$1"
[ "$mode" = light ] || mode=dark
iface=org.gnome.desktop.interface

if [ "$mode" = dark ]; then scheme=prefer-dark; preferDark=true; else scheme=prefer-light; preferDark=false; fi
[ "$(gsettings get $iface color-scheme 2>/dev/null)" = "'$scheme'" ] || gsettings set $iface color-scheme "$scheme"

themeDir() {
    local d
    for d in "$HOME/.local/share/themes" "$HOME/.themes" /usr/share/themes; do
        [ -d "$d/$1" ] && { echo "$d/$1"; return 0; }
    done
    return 1
}

cur=$(gsettings get $iface gtk-theme 2>/dev/null); cur=${cur//\'/}
base=$cur
for suf in -Dark -dark -Light -light; do base=${base%"$suf"}; done
case "$base" in Adwaita|HighContrast|"") base="";; esac
new=""
if [ -n "$base" ]; then
    if [ "$mode" = dark ]; then cands="$base-Dark $base-dark"; else cands="$base-Light $base-light $base"; fi
    for c in $cands; do themeDir "$c" >/dev/null && { new=$c; break; }; done
fi
[ -n "$new" ] || new=$cur

if [ -n "$new" ] && [ "$new" != "$cur" ]; then
    gsettings set $iface gtk-theme "$new"
fi

for v in 3.0 4.0; do
    ini="$HOME/.config/gtk-$v/settings.ini"
    [ -f "$ini" ] || continue
    sed -i -E "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=$preferDark/; s/^gtk-theme-name=.*/gtk-theme-name=$new/" "$ini"
done

# GTK4: refresh ~/.config/gtk-4.0/gtk.css from the chosen variant, keeping the colors.css import
src=$(themeDir "$new")/gtk-4.0
g4="$HOME/.config/gtk-4.0"
if [ -n "$new" ] && [ -f "$src/gtk.css" ] && [ -d "$g4" ]; then
    marker="$g4/.qs-gtk4-theme"
    if [ "$(cat "$marker" 2>/dev/null)" != "$new" ] || ! [ -s "$g4/gtk.css" ]; then
        tmp=$(mktemp "$g4/.gtk.css.XXXXXX")
        cat "$src/gtk.css" > "$tmp"
        [ -f "$g4/colors.css" ] && printf "\n@import 'colors.css';" >> "$tmp"
        chmod 644 "$tmp"; mv -f "$tmp" "$g4/gtk.css"
        for f in gtk-dark.css assets; do
            [ -e "$src/$f" ] && ln -sfn "$src/$f" "$g4/$f"
        done
        echo "$new" > "$marker"
    fi
fi
exit 0
