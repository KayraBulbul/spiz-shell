package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:sys/posix"

main :: proc() {
	for {
		free_all(context.temp_allocator)
		fmt.print("spiz-shell $ ")

		buf: [256]byte
		n, err := os.read(os.stdin, buf[:])
		if err != nil || n == 0 {
			break
		}

		tokens, token_err := tokenise(buf[:n])
		if token_err != .OK {
			fmt.eprintf("error: while tokenising: %v\n", token_err)
			continue
		}

		if len(tokens) == 0 {
			continue
		}

		command, found := find_builtin(tokens[0])
		if found {
			command.procedure(tokens[1:])
		} else if command_path, found := find_in_path(tokens[0], context.temp_allocator); found {
			pid := posix.fork()
			switch pid {
			case -1:
				fmt.eprint("error: while forking")
			case 0:
				args := make([dynamic]cstring, context.temp_allocator)
				for token in tokens {
					append(&args, strings.clone_to_cstring(token))
				}
				append(&args, nil)
				posix.execv(strings.clone_to_cstring(command_path), raw_data(args))
                fmt.eprintf("error: couldn't execute command: %s", tokens[0])
                posix._exit(126)
			case:
                posix.waitpid(pid, nil, {})
			}
		} else {
			fmt.printf("%s: command not found\n", tokens[0])
		}
	}
}

TokenState :: enum {
	Unquoted,
	DoubleQuotes,
	SingleQuotes,
}

TokenError :: enum {
	OK,
	UNCLOSED_QUOTES,
}

tokenise :: proc(input: []byte) -> ([dynamic]string, TokenError) {
	tokens := make([dynamic]string, context.temp_allocator)
	in_token := false
	state: TokenState = .Unquoted
	str: string

	for b, i in input {
		switch state {
		case .Unquoted:
			if is_space(b) {
				if in_token {
					append(&tokens, str)
					str = ""
					in_token = false
				}
			} else if b == '"' {
				in_token = true
				state = .DoubleQuotes
			} else if b == '\'' {
				in_token = true
				state = .SingleQuotes
			} else {
				in_token = true
				str = strings.concatenate({str, string(input[i:i + 1])}, context.temp_allocator)
			}
		case .DoubleQuotes:
			if b == '"' {
				state = .Unquoted
			} else {
				str = strings.concatenate({str, string(input[i:i + 1])}, context.temp_allocator)
			}
		case .SingleQuotes:
			if b == '\'' {
				state = .Unquoted
			} else {
				str = strings.concatenate({str, string(input[i:i + 1])}, context.temp_allocator)
			}
		}
	}

	if state == .Unquoted {
		if in_token {
			append(&tokens, str)
		}
	} else {
		return {}, .UNCLOSED_QUOTES
	}

	return tokens, .OK
}

is_space :: proc(b: byte) -> bool {
	return b == ' ' || b == '\t' || b == '\n' || b == '\r'
}
