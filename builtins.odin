package main

import "core:fmt"
import "core:os"

Command :: struct {
	name:      string,
	procedure: proc(_: []string),
}

BUILT_IN_COMMANDS :: []Command{{"echo", echo}, {"exit", exit}, {"type", type}}

find_builtin :: proc(command: string) -> (Command, bool) {
	for builtin in BUILT_IN_COMMANDS {
		if builtin.name == command {
			return builtin, true
		}
	}

	return {}, false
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
