#!/usr/bin/env bash

# Get timestamp
now=$(date +%s)

# GLOBAL PARAMETERS
FONTS="hack monaspace mononoki go-mono jetbrains-mono sauce-code-pro open-dyslexic"
MY_REPO=https://github.com/josephbharrison/oni

TMP_DIR=${HOME}/tmp
SOURCE_DIR=${TMP_DIR}/oni
CONFIG_DIR=${HOME}/.config
CODE_DIR=${HOME}/code

# nullify output
function null(){
    "$@" &> /dev/null
}

# Prerequisite checker
function check_prereqs(){
    echo -en "Checking prereqs: "
    res=$(brew list &> /dev/null || return 1)
    if [[ $? -ne 0 ]]; then
        echo "MISSING"
        echo "Installing homebrew: "
        url="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"
        if command -v sudo &> /dev/null && ! sudo -n -v &> /dev/null; then
            sudo -v || return 1
        fi
        /bin/bash -c "NONINTERACTIVE=1 $(curl -fsSL ${url})"
        softwareupdate --install-rosetta --agree-to-license
    fi
    null brew update || (echo "try running brew update manually for more info" && return 1)
}

# fail and exit
function fail(){
    echo "FAILED $@"
    exit 1
}

# OK response
function ok(){
    echo "OK"
}

# Install a single oni-managed file, backing up the existing one only if it differs
function install_file(){
    local src=$1 dest=$2
    mkdir -p "$(dirname "$dest")" || return 1
    if [[ -e $dest ]] && ! cmp -s "$src" "$dest"; then
        mv -f "$dest" "${dest}.${now}.bak" || return 1
    fi
    cp -f "$src" "$dest"
}

# Install oni-managed files from src into dest, leaving all other files in dest untouched
function install_files(){
    local src=$1 dest=$2 file
    while IFS= read -r file; do
        file=${file#./}
        install_file "$src/$file" "$dest/$file" || return 1
    done < <(cd "$src" && find . -type f)
}

# brew package installer
function brewster(){
    package=$1
    name=$2
    [[ -z $name ]] && name=$package
    res=$(null brew list $package)
    if [[ $? -ne 0 ]]; then
        echo -en "Installing $name: "
        null brew install $package || return 1
    else
        echo -en "Updating $name: "
        null brew upgrade $package || return 1
    fi
    return 0
}

# pip package installer
function pipster(){
    # piptest=$(which pip)
    # if [[ $? -ne 0 ]]; then
    #     if [[ -f "/usr/bin/pip3" ]];then
    #         sudo mkdir -p /usr/local/bin
    #         sudo ln -s /usr/bin/pip3 /usr/local/bin/pip
    #     fi
    # fi
    package=$1
    name=$2
    [[ -z $name ]] && name=$package
    res=$(null pip list $package)
    if [[ $? -ne 0 ]]; then
        echo -en "Installing $name: "
        null pip install $package || return 1
    else
        echo -en "Updating $name: "
        null pip install $package --upgrade || return 1
    fi
    return 0
}

# font installer
function install_fonts(){
    echo -en "Installing fonts: "
    for font in $FONTS
    do
        res=$(null brew list --cask font-${font}-nerd-font)
        if [[ $? -ne 0 ]]; then
            [[ -f $HOME/Library/Fonts/${font}* ]] \
                && null sudo rm -f $HOME/Library/Fonts/${font}*
        fi
        if [[ ! -f "$HOME/Library/Fonts/${font}*" ]]; then
            null brew install font-${font}-nerd-font --force || return 1
        else
            null brew upgrade font-${font}-nerd-font --force || return 1
	    fi
    done
    return 0
}

# rust toolchain installer
function install_rust(){
    echo -en "Installing rust tools: "
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y &> /dev/null || return 1
    return 0
}

# shell tools installer
function install_cli_tools(){
    brewster gnu-sed sed
}

# npm installer
function install_npm(){
    brewster npm
}

# npm installer
function install_nvm(){
    brewster nvm
}

# golang installer
function install_golang(){
    brewster golang
}

# starship installer
function install_starship(){
    brewster starship
}

# tmux installer
function install_tmux(){
    brewster tmux
}

# pass installer
function install_pass(){
    brewster pass
}

# tldr installer
function install_tldr(){
    brewster tealdeer tldr
    null tldr --update
    return 0
}

# fzf installer
function install_rg(){
    brewster rg ripgrep
}

# fzf installer
function install_fzf(){
    brewster fzf
}

# ueberzug installer
function install_ueberzug(){
    brewster jstkdng/programs/ueberzugpp ueberzug
}

# stern installer
function install_stern(){
    brewster stern
}

# kubectl installer
function install_kubectl(){
    brewster kubectl
}

# wezterm installer
function install_wezterm(){
    # Install wezterm
    res=$(null brew list wezterm)
    if [[ $? -ne 0 ]]; then
        echo -en "Installing wezterm: "
        null brew install --cask wezterm --force || return 1
    else
        echo -en "Updating wezterm: "
        null brew upgrade --cask wezterm --force || return 1
    fi
    return 0
}

# neovim installer
function install_neovim(){
    brewster nvim neovim
}

# pip installer
function install_pip(){
    pipster pip pip
}

# pynvim installer
function install_pynvim(){
    pipster pynvim
}

# pillow installer
function install_pillow(){
    pipster pillow
}

# jupyter installer
function install_jupyter(){
    pipster jupyterlab jupyter-lab
}

# pnglatex installer
function install_pnglatex(){
    pipster pnglatex
}

# pip installer
function install_cairosvg(){
    pipster cairosvg
}

# plotly installer
function install_plotly(){
    pipster plotly
}

# kaleido installer
function install_kaleido(){
    pipster kaleido
}

# Configure Oni
function configure_oni(){
    mkdir -p $TMP_DIR
    echo -en "Configuring oni: "

    mkdir -p $CONFIG_DIR

    # Download configurations
    [[ -d $SOURCE_DIR ]] && rm -rf $SOURCE_DIR
    null git clone --depth=1 $MY_REPO $SOURCE_DIR || return 1
    if [[ ! -d $CODE_DIR/oni ]]; then
        mkdir -p $CODE_DIR
        cp -r $SOURCE_DIR $CODE_DIR/oni
    fi

    # Only oni-managed files are installed; existing files that differ are backed up
    # as <file>.<timestamp>.bak and all other files are left untouched

    # Configure oni-nvim
    install_files $SOURCE_DIR/nvim $CONFIG_DIR/nvim || return 1

    # Configure tmux
    install_file $SOURCE_DIR/tmux/tmux.conf $CONFIG_DIR/tmux/tmux.conf || return 1
    [[ -d $CONFIG_DIR/tmux/plugins/tpm ]] \
        || null git clone https://github.com/tmux-plugins/tpm $CONFIG_DIR/tmux/plugins/tpm
    null $CONFIG_DIR/tmux/plugins/tpm/bin/install_plugins

    # Configure wezterm
    install_files $SOURCE_DIR/wezterm $CONFIG_DIR/wezterm || return 1

    # Configure starship
    install_files $SOURCE_DIR/starship $CONFIG_DIR/starship || return 1
    install_file $SOURCE_DIR/starship/starship.macos $CONFIG_DIR/starship.toml || return 1

    # Configure bash
    install_file $SOURCE_DIR/bash/.bash_profile ${HOME}/.bash_profile || return 1

    # Configure zsh
    [[ -d ~/.oh-my-zsh ]] \
        || null sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
    null git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
    if [[ -f ${HOME}/.zshrc.append ]]; then
        echo -e "\n# ~/.zshrc.append" >> $SOURCE_DIR/zsh/.zshrc
        cat ${HOME}/.zshrc.append >> $SOURCE_DIR/zsh/.zshrc
    fi
    install_file $SOURCE_DIR/zsh/.zshrc ${HOME}/.zshrc || return 1

    return 0
}

# Main installer
function install(){
    # oni components
    components="fonts rust cli_tools npm nvm golang starship tmux pass tldr rg fzf kubectl stern wezterm neovim"
    for component in $components
    do
        installers="${installers} install_${component}"
    done

    # initialize installers
    steps="check_prereqs $installers"
    for step in $steps
    do
        $step && ok || fail $step
    done

    if [[ $@ != *"--skip-configure"* ]]; then
        configure_oni && ok || fail
    fi

    echo "Installation complete"
}

# Post install message
function start(){
    cat $SOURCE_DIR/images/startup-splash.ansi
}

# initialize main installer
install $@

# exit on optional input
[[ -e $@ ]] && exit 0

# launch wezterm with `getting_started` message
export MSG="$(start)"; wezterm \
    --config background="{}" \
    --config colors="{background='rgba(20,20,20,0.80)', selection_fg = 'none', selection_bg = 'rgba(90% 90% 90% 90%)',}" start \
    -- bash --rcfile ~/.bash_profile -c "echo -e '$MSG'; source ~/.bash_profile; bash --rcfile ~/.bash_profile"
