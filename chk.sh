#!/bin/bash

wsm=./ifind.wasm
wsm=./opt.wasm

needle=$((0x42))

int2i32le() {
	local i32needle
	i32needle=$1
	readonly i32needle

	isys='import sys;'
	istr='import struct;'

	imports="${isys} ${istr} import os;"

	ENV_I32NEEDLE=$i32needle python3 -c "${imports}"' sys.stdout.buffer.write(
    struct.Struct("<i").pack(int(os.getenv("ENV_I32NEEDLE"))),
  )'
}

input0() {
	(
		int2i32le ${needle}
		printf ''
	)
}

input1() {
	(
		int2i32le ${needle}
		printf '4200 0000' | xxd -r -ps
	)
}

input2() {
	(
		int2i32le ${needle}
		(
			printf '4200 0000'
			printf '4300 0000'
		) | xxd -r -ps
	)
}

input16384() {
	(
		int2i32le ${needle}
		(
			printf '4200 0000'
		) |
			xxd -r -ps |
      cat \
        - \
        <(
          dd if=/dev/zero bs=4 count=16383 status=none
        )
	)
}

input16GiB() {
	(
		int2i32le ${needle}
		(
			printf '4200 0000'
		) |
			xxd -r -ps |
      cat \
        <(
          dd if=/dev/zero bs=1048576 count=16384 status=progress
        ) \
        -
	)
}

ifind4wazero() {
	wazero run "${wsm}"
}

input16GiB | ifind4wazero
echo $?
