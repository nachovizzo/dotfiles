get_remote() {
    git remote -vv | tail -n1 | awk '{print $2}' | tr -d '\n' | xcopy
}

open_remote() {
    open $(git remote -vv | grep origin | tail -n1 | awk '{print $2}' | xargs -I URL sh -c "echo URL | grep https || echo URL | sed 's/:/\//' | sed 's/^.*@/https:\/\//'") 1>/dev/null
}

grab() {
    realpath "$1" | tr -d "\n" | xcopy
}

cpp_sources() {
    find . -regextype posix-extended -regex \
        ".*\.(cpp|cxx|cc|hpp|hxx|h)" |
        grep -vE "^./(build|3rdparty)/"
}

filename() {
    BASENAME="$(basename -- $1)"
    FILENAME=${BASENAME%.*}
    echo $FILENAME
}

check_includes() {
    grep -rhE '^#include\s+(<|").*(>|")' | sort | uniq
}

check_imports() {
    grep -rh import | sort | uniq
}

zip_folder() {
    folder="$1"
    echo "Creating zip file of $folder"
    zip -r $folder.zip $folder
}

run_docker_cwd() {
    docker run --rm -it -u 1000:1000 -v $(realpath .):/workspace -w /workspace $1
}

run_root_docker_cwd() {
    docker run --rm -it -v $(realpath .):/workspace -w /workspace $1
}

gitignore() {
    curl -sLw n https://www.toptal.com/developers/gitignore/api/$@
}

replace_word() {
    old_word="$1"
    new_word="$2"
    grep -rl ${old_word} . | xargs sed -i "s/${old_word}/${new_word}/g"
}

source ~/.local/bin/video_utils
