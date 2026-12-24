#!/bin/bash

## command line tools
xcode-select --install

## install homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

## JDK 17 を既定とし、明示された JAVA_HOME を優先する
brew install openjdk@17 || exit 1
jdk_prefix=$(brew --prefix openjdk@17) || exit 1
jdk_home="$jdk_prefix/libexec/openjdk.jdk/Contents/Home"
export JAVA_HOME="${JAVA_HOME:-$jdk_home}"
export PATH="$JAVA_HOME/bin:$PATH"
export CPPFLAGS="-I$JAVA_HOME/include${CPPFLAGS:+ $CPPFLAGS}"

java_default='export JAVA_HOME="${JAVA_HOME:-'"$jdk_home"'}"'
for profile in "$HOME/.zprofile" "$HOME/.zshrc"; do
  # 旧版の setting.sh が追加した行だけを削除する
  if grep -Fxq 'export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"' "$profile" 2>/dev/null; then
    sed -i '' '/^export PATH="\/opt\/homebrew\/opt\/openjdk\/bin:\$PATH"$/d' "$profile" || exit 1
  fi
  if ! grep -Fq "$java_default" "$profile" 2>/dev/null; then
    printf '\n%s\n' "$java_default" >> "$profile" || exit 1
  fi
  if ! grep -Fxq -e 'export PATH="$JAVA_HOME/bin:$PATH"' -e 'path=("$JAVA_HOME/bin" "${path[@]}")' "$profile" 2>/dev/null; then
    printf '\n%s\n%s\n' 'typeset -U path PATH' 'path=("$JAVA_HOME/bin" "${path[@]}")' >> "$profile" || exit 1
  fi
done

## install ansible
brew install ansible

## installl plugin
ansible-galaxy collection install community.general
