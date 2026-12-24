#!/bin/sh

if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [TEXMF_ROOT]" >&2
    exit 2
fi

if [ "$#" -eq 1 ]; then
    texmf_root=$1
else
    if ! texmf_root=$(kpsewhich -var-value=TEXMFHOME); then
        echo "Cannot query TEXMFHOME. Pass a TEXMF root as an argument." >&2
        exit 2
    fi
    case "$texmf_root" in
        /*) ;;
        *) texmf_root= ;;
    esac
    case "$texmf_root" in
        *'$'*|*':'*|*'{'*|*'}'*|*'
'*) texmf_root= ;;
    esac
fi
if [ -z "$texmf_root" ]; then
    echo "Expected a single resolved TEXMFHOME. Pass a TEXMF root as an argument." >&2
    exit 2
fi

script_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 1
if [ -f "$script_dir/impe.sty" ]; then
    repo_root=$script_dir
    package_source_root=$script_dir
else
    repo_root=$(CDPATH= cd -P "$script_dir/.." && pwd) || exit 1
    package_source_root=$repo_root/package
fi

package_root=$texmf_root/tex/latex/impe
warning_count=0

warn_install()
{
    warning_count=$((warning_count + 1))
    echo "WARNING: $*" >&2
}

fail_install()
{
    echo "Installation failed: $*" >&2
    exit 1
}

copy_managed_file()
{
    source_file=$1
    target_file=$2
    [ ! -d "$target_file" ] || fail_install "Expected a file at $target_file"
    target_parent=$(dirname "$target_file")
    if ! mkdir -p "$target_parent"; then
        fail_install "Failed to create directory: $target_parent"
    fi
    if ! cp -f "$source_file" "$target_file"; then
        fail_install "Failed to copy $source_file -> $target_file"
    fi
}

remove_stale_item()
{
    stale_path=$1
    if [ -e "$stale_path" ] || [ -L "$stale_path" ]; then
        if ! rm -rf "$stale_path"; then
            fail_install "Failed to remove stale item: $stale_path"
        fi
    fi
}

sync_managed_directory()
{
    source_root=$1
    target_root=$2
    if [ -e "$target_root" ] || [ -L "$target_root" ]; then
        if ! rm -rf "$target_root"; then
            fail_install "Failed to replace managed directory: $target_root"
        fi
    fi
    if ! mkdir -p "$target_root"; then
        fail_install "Failed to create directory: $target_root"
    fi
    if ! cp -R "$source_root/." "$target_root/"; then
        fail_install "Failed to copy managed directory $source_root -> $target_root"
    fi
}

if [ -d "$repo_root/assets/fonts" ]; then
    has_bundled_assets=true
    install_flavor=full
else
    has_bundled_assets=false
    install_flavor=core
fi

echo "Installing IMPE LaTeX System to user texmf..."
echo "  Source:      $repo_root"
echo "  Destination: $package_root"
echo "  Package:     $install_flavor"

if [ "$has_bundled_assets" = true ]; then
    echo "  Bundled font library: present"
    echo "  Note: public Full archives include only files listed in font_licenses/approved-public-fonts.txt"
else
    echo "  Bundled font library: not present"
    echo "  Note: this is a core install; fonts must be provided separately"
fi

runtime_files="impe-system.tex impe-class-options.tex impe.sty impeart.cls impebook.cls beamerthemeClean.sty impebeamer.cls"
runtime_files="$runtime_files beamerthemeYing.sty beamercolorthemeYing.sty beamerfontthemeYing.sty
               beamerinnerthemeYing.sty beamerouterthemeYing.sty"
for file in $runtime_files; do
    [ -f "$package_source_root/$file" ] || fail_install "Missing $package_source_root/$file"
done
for file in core/system/impe-system-core.tex core/lua/impe-router.lua core/lua/impe-font-access.lua \
            catalog/impe-fonts-catalog.tex modules/layout/impe-layout-components.tex; do
    [ -f "$repo_root/$file" ] || fail_install "Missing $repo_root/$file"
done

if ! mkdir -p "$package_root"; then
    echo "Failed to create package directory: $package_root" >&2
    exit 1
fi

for file in $runtime_files; do
    copy_managed_file "$package_source_root/$file" "$package_root/$file"
done

if [ -f "$package_source_root/impe.local.example.tex" ]; then
    copy_managed_file "$package_source_root/impe.local.example.tex" "$package_root/impe.local.example.tex"
fi

if [ -f "$package_root/impereport.cls" ]; then
    rm -f "$package_root/impereport.cls" || fail_install "Failed to remove retired report class"
fi

for directory in core catalog modules assets font_licenses; do
    if [ -d "$repo_root/$directory" ]; then
        sync_managed_directory "$repo_root/$directory" "$package_root/$directory"
    fi
done

installed_local_override=$package_root/impe.local.tex
if [ "$has_bundled_assets" = true ]; then
    installed_font_root=$package_root/assets/fonts
    write_auto_override=true
    if [ -f "$installed_local_override" ] &&
        ! grep -F 'Auto-generated during installation' "$installed_local_override" >/dev/null 2>&1; then
        write_auto_override=false
        echo "  Preserving user-managed impe.local.tex."
    fi
    if [ "$write_auto_override" = true ]; then
        if ! printf '%s\n' \
            '% Auto-generated during installation.' \
            '% This file anchors the bundled font root inside the installed texmf tree.' \
            "\\SetCatalogFontRoot{$installed_font_root}" >"$installed_local_override"; then
            fail_install "Failed to write $installed_local_override"
        fi
    fi
elif [ -f "$installed_local_override" ] &&
    grep -F 'Auto-generated during installation' "$installed_local_override" >/dev/null 2>&1; then
    remove_stale_item "$installed_local_override"
fi

if command -v mktexlsr >/dev/null 2>&1; then
    echo "Refreshing TeX filename database with mktexlsr..."
    if ! mktexlsr "$texmf_root"; then
        warn_install "mktexlsr failed. Refresh the TeX filename database manually if needed."
    fi
else
    warn_install "mktexlsr not found in PATH. Refresh the TeX filename database manually if needed."
fi

echo
echo "Installation complete."
echo "You can now use:"
echo '  \documentclass{impebeamer}'
echo '  \UseTemplateSet{...}'
if [ "$has_bundled_assets" = true ]; then
    echo "Bundled font assets were installed with this package."
else
    echo "No bundled font assets were installed; point your local setup to a font library if needed."
fi

if [ "$warning_count" -gt 0 ]; then
    echo
    echo "Completed with $warning_count warning(s)."
fi
