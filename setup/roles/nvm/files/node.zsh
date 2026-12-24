# AI: 同じ階層では .nvmrc、asdf の nodejs 指定、.node-version の順に優先する。
# 親ディレクトリよりも現在地に近い指定を優先する。
export NVM_DIR="$HOME/.nvm"
# Node.js の自動選択は nvm 本体を使わない。補完は nvm_ls を直接呼ぶ。
typeset -g _nvm_root="$NVM_DIR"
if [[ ! -s "$_nvm_root/nvm.sh" ]]; then
  _nvm_root="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm"
fi
if [[ -s "$_nvm_root/nvm.sh" ]] && (( ! $+functions[nvm] )); then
  _load_nvm() {
    unfunction nvm nvm_ls
    source "$_nvm_root/nvm.sh" --no-use
  }
  nvm()    { _load_nvm && nvm "$@"; }
  nvm_ls() { _load_nvm && nvm_ls "$@"; }
fi
if [[ -o interactive ]]; then
  if [[ -s "$NVM_DIR/bash_completion" ]]; then
    source "$NVM_DIR/bash_completion"
  elif [[ -s "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/etc/bash_completion.d/nvm" ]]; then
    source "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/etc/bash_completion.d/nvm"
  fi
fi

switch_node_version() {
  emulate -L zsh
  local dir=$PWD manager=nvm version='' tool rest bin
  local installs="${ASDF_DATA_DIR:-$HOME/.asdf}/installs/nodejs" executable
  [[ -r "$NVM_DIR/alias/default" ]] || return 0
  local fallback=$(<"$NVM_DIR/alias/default")
  while true; do
    if [[ -f "$dir/.nvmrc" && -r "$dir/.nvmrc" ]]; then
      read -r version rest < "$dir/.nvmrc"
      break
    fi
    if [[ -f "$dir/.tool-versions" && -r "$dir/.tool-versions" ]]; then
      while read -r tool version rest || [[ -n $tool ]]; do
        if [[ $tool == nodejs ]]; then
          manager=asdf
          break 2
        fi
      done < "$dir/.tool-versions"
      version=''
    fi
    if [[ -f "$dir/.node-version" && -r "$dir/.node-version" ]]; then
      read -r version rest < "$dir/.node-version"
      break
    fi
    [[ $dir == / ]] && break
    dir=${dir:h}
  done

  version=${version:-$fallback}
  if [[ $manager == asdf ]]; then
    # 共通の shims を先頭に移すと、ほかのツールまで上書きしてしまう。
    local asdf_bin=${commands[asdf]:-${HOMEBREW_PREFIX:-/opt/homebrew}/bin/asdf}
    if executable=$("$asdf_bin" which node 2>/dev/null) &&
       [[ $executable == "$installs"/*/bin/node ]]; then
      bin=${executable:h}
    fi
  elif [[ $version =~ '^v?[0-9]+(\.[0-9]+){0,2}(\.x)?$' ]]; then
    # nvm use の起動コストを避け、部分指定はインストール済みの最新版に解決する。
    local prefix=${${version#v}%.x}
    local -a matches
    bin="$NVM_DIR/versions/node/v$prefix/bin"
    if [[ ! -x $bin/node ]]; then
      matches=("$NVM_DIR"/versions/node/v"$prefix".*/bin/node(NnOn-.))
      [[ -n $matches[1] ]] && bin=${matches[1]:h}
    fi
  fi
  if [[ -z $bin || ! -x $bin/node ]]; then
    print -ru2 -- "Node.js $version ($manager) を解決できません。既定の $fallback を使用します。"
    bin="$NVM_DIR/versions/node/v${fallback#v}/bin"
  fi
  [[ -x $bin/node ]] || { print -ru2 -- "Node.js の既定バージョンを確認してください。"; return 1; }

  [[ $path[1] == "$bin" ]] && return 0
  path=("${(@)path:#$NVM_DIR/versions/node/*/bin}")
  path=("${(@)path:#$installs/*/bin}")
  if [[ $bin == "$installs"/* ]]; then
    unset NVM_BIN NVM_INC
  else
    export NVM_BIN=$bin NVM_INC="${bin:h}/include/node"
  fi
  path=("$bin" "${path[@]}")
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd switch_node_version
switch_node_version
