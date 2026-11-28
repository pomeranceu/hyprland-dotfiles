make_graph() {
    local value="$1" file="$2"
    printf '%s\n' "$value" >> "$file"
    tail -n 12 "$file" > "${file}.tmp" && mv "${file}.tmp" "$file"

    local -a levels=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
    local graph="" sample index
    while IFS= read -r sample; do
        [[ "$sample" =~ ^[0-9]+$ ]] || continue
        index=$((sample * 7 / 100))
        (( index > 7 )) && index=7
        graph+="${levels[$index]}"
    done < "$file"
    printf '%s' "$graph"
}
