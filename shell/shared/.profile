## PATH setup

case "$OSTYPE" in
    darwin*)
        export PATH=
        eval "$(/usr/libexec/path_helper -s)"
        ;;
esac

# Debian's /etc/profile resets PATH to a small system default. That is bad
# when this profile is sourced from an already-prepared container environment
# (for example pi's helper tools in ~/.pi/agent/bin, Spack-loaded packages,
# /app/node_modules/.bin, etc.). Source /etc/profile for normal system setup,
# but merge the incoming PATH back afterwards without duplicating entries.
_radian_path_before_etc_profile=$PATH
if [ -f /etc/profile ]; then
    . /etc/profile
fi
if [ -n "$_radian_path_before_etc_profile" ]; then
    _radian_path_after_etc_profile=$PATH
    PATH=$_radian_path_before_etc_profile
    _radian_old_ifs=$IFS
    IFS=:
    for _radian_path_entry in $_radian_path_after_etc_profile; do
        if [ -n "$_radian_path_entry" ]; then
            case ":$PATH:" in
                *:"$_radian_path_entry":*) ;;
                *) PATH="$PATH:$_radian_path_entry" ;;
            esac
        fi
    done
    IFS=$_radian_old_ifs
    unset _radian_old_ifs _radian_path_entry _radian_path_after_etc_profile
    export PATH
fi
unset _radian_path_before_etc_profile

## External configuration
### ~/.profile.local

if [ -f ~/.profile.local ]; then
    . ~/.profile.local
fi

## gpg-agent

if command -v gpg-connect-agent >/dev/null 2>&1; then

    gpg_restart() {
        gpg-connect-agent reloadagent /bye
    }

    gpg_forget() {
        gpg-connect-agent reloadagent /bye
    }

fi

## ssh-agent

if command -v ssh-agent >/dev/null 2>&1; then

    ssh_connect() {
        if [ -n "$HOME" ] && [ -f "$HOME/.ssh/agent-info" ]; then
            eval "$(cat "$HOME/.ssh/agent-info")" >/dev/null
        fi
    }

    ssh_connected() {
        ps -p "$SSH_AGENT_PID" 2>&1 | grep -qF ssh-agent
    }

    ssh_forget() {
        ssh-add -D
    }

    ssh_restart() {
        if [ -n "$HOME" ]; then
            # $USER is not guaranteed to be set in container environments. When
            # it is empty, procps-ng pkill treats `-U` as missing an argument and
            # prints its help text. Use the numeric current UID instead.
            pkill -U "$(id -u)" ssh-agent
            mkdir -p "$HOME/.ssh"
            ssh-agent ${SSH_AGENT_ARGS:--t 86400} > "$HOME/.ssh/agent-info"
            ssh_connect
        fi
    }

    ssh_connect
    if ! ssh_connected; then
        ssh_restart
    fi

fi

export NPM_CONFIG_UPDATE_NOTIFIER=false
export PIP_DISABLE_PIP_VERSION_CHECK=1
