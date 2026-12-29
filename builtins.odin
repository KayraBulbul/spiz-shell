package main

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:sys/posix"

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
		} else if dir, found := find_in_path(command, context.temp_allocator); found {
			fmt.printf("%s is %s\n", command, dir)
		} else {
			fmt.printf("%s: not found\n", command)
		}
	}
}

find_in_path :: proc(command: string, allocator: runtime.Allocator) -> (string, bool) {
	if strings.contains(command, "/") {
		if is_executable(command, allocator) {
			return command, true
		}
	} else if path, ok := os.lookup_env("PATH", allocator); ok {
		list, err := os.split_path_list(path, allocator)
		if err != nil {
			fmt.eprintf("error: while spliting PATH: %v\n", err)
			return "", false
		}

		for path in list {
			command_path := fmt.tprintf("%s/%s", path, command)
			if is_executable(command_path, allocator) {
				return command_path, true
			}
		}
	}

	return "", false
}

is_executable :: proc(path: string, allocator: runtime.Allocator) -> bool {
	if os.is_file(path) {
		if result := posix.access(strings.clone_to_cstring(path, allocator), {.X_OK});
		   result == .OK {
			return true
		}
	}
	return false
}
