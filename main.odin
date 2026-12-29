package main

import "core:fmt"
import "core:os"

main :: proc() {
	for {
    free_all(context.temp_allocator)
		fmt.print("spiz-shell $ ")

		buf: [256]byte
		n, err := os.read(os.stdin, buf[:])
		if err != nil || n == 0 {
			break
		}

		tokens := tokenise(buf[:n])
		defer delete(tokens)

		if len(tokens) == 0 {
			continue
		}

		command, found := find_builtin(tokens[0])
		if found {
			command.procedure(tokens[1:])
		} else {
			fmt.printf("%s: command not found\n", tokens[0])
		}
	}
}

tokenise :: proc(input: []byte) -> [dynamic]string {
	tokens: [dynamic]string
	in_token := false
	start := 0

	for b, i in input {
		if is_space(b) {
			if in_token {
				append(&tokens, string(input[start:i]))
				in_token = false
			}
		} else if !in_token {
			in_token = true
			start = i
		}
	}

	if in_token {
		append(&tokens, string(input[start:]))
	}

	return tokens
}

is_space :: proc(b: byte) -> bool {
	return b == ' ' || b == '\t' || b == '\n' || b == '\r'
}
