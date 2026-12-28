package main

import "core:fmt"
import "core:os"

Command :: struct {
	name:      string,
	procedure: proc(_: []string),
}

BUILT_IN_COMMANDS :: []Command{{"echo", echo}, {"exit", exit}, {"type", type}}

main :: proc() {
	for {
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

find_builtin :: proc(command: string) -> (Command, bool) {
	for builtin in BUILT_IN_COMMANDS {
		if builtin.name == command {
			return builtin, true
		}
	}

	return {}, false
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

exit :: proc(_: []string) {
	os.exit(0)
}

echo :: proc(input: []string) {
  if len(input) == 0 {
    fmt.printf("\n")
    return
  }

	for token, i in input {
		if (i == len(input) - 1) {
			fmt.printf("%s\n", token)
		} else {
			fmt.printf("%s ", token)
		}
	}
}

type :: proc(input: []string) {
	for command in input {
		_, found := find_builtin(command)
		if found {
			fmt.printf("%s is a shell command\n", command)
		} else {
			fmt.printf("%s: not found\n", command)
		}
	}
}
