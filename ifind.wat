(module

  (import "wasi_snapshot_preview1" "proc_exit" (func $proc_exit (param i32)))

  (import "wasi_snapshot_preview1" "fd_read"
    (func $fd_read (param i32 i32 i32 i32) (result i32)))

  (global $STDIN i32 (i32.const 0))
  (global $STDOUT i32 (i32.const 1))
  (global $STDERR i32 (i32.const 2))

  (global $FD_READ_IOVEC_PTR i32 (i32.const 0x0001_0000))
  (global $FD_READ_IOBUF_PTR i32 (i32.const 0x0002_0000))
  (global $FD_READ_BREAD_PTR i32 (i32.const 0x0003_0000))

  (memory (export "memory") 4)

  (func $io_fd2buf
    (param $ptr2buf i32)
    (param $fd i32)
    (param $iovec_ptr i32)
    (param $bread_ptr i32)
    (param $len i32)

    (result i32) ;; num bytes read

    ;; setup the iovec
    local.get $iovec_ptr
    local.get $ptr2buf
    i32.store
    local.get $iovec_ptr
    local.get $len
    i32.store offset=4

    local.get $fd
    local.get $iovec_ptr
    i32.const 1 ;; single buffer
    local.get $bread_ptr
    call $fd_read
    i32.const 0
    i32.ne
    if
      i32.const 1
      call $proc_exit
    end

    local.get $bread_ptr
    i32.load
  )

  (func $io_fd2page_full_try
    (param $ptr2page i32)
    (param $fd i32)
    (param $iovec_ptr i32)
    (param $bread_ptr i32)

    (result i32) ;; num bytes read

    (local $bytes_read_tot i32)
    (local $bytes_read_cur i32)

    (local $ptr i32)

    (local $bytes2read i32)

    i32.const 0
    local.set $bytes_read_tot

    i32.const 0
    local.set $bytes_read_cur

    loop
      i32.const 65536
      local.get $bytes_read_tot
      i32.eq
      ;; return when fully read
      if
        i32.const 65536
        return
      end

      ;; compute the ptr
      local.get $ptr2page
      local.get $bytes_read_tot
      i32.add
      local.set $ptr

      ;; compute bytes2read
      i32.const 65536
      local.get $bytes_read_tot
      i32.sub
      local.set $bytes2read

      local.get $ptr
      local.get $fd
      local.get $iovec_ptr
      local.get $bread_ptr
      local.get $bytes2read
      call $io_fd2buf
      local.tee $bytes_read_cur
      i32.eqz
      ;; return on EOF
      if
        local.get $bytes_read_tot
        return
      end

      ;; update the tot
      local.get $bytes_read_cur
      local.get $bytes_read_tot
      i32.add
      local.set $bytes_read_tot

      br 0
    end

    unreachable
  )

  (func $io_stdin2int32le (result i32)
    ;; setup the iovec
    global.get $FD_READ_IOVEC_PTR
    global.get $FD_READ_IOBUF_PTR
    i32.store
    global.get $FD_READ_IOVEC_PTR
    i32.const 4 ;; 32-bit integer = 4 bytes
    i32.store offset=4

    global.get $STDIN
    global.get $FD_READ_IOVEC_PTR
    i32.const 1 ;; single buffer
    global.get $FD_READ_BREAD_PTR
    call $fd_read
    i32.const 0
    i32.ne
    if
      i32.const 1
      call $proc_exit
    end

    global.get $FD_READ_BREAD_PTR
    i32.load
    i32.const 4
    i32.ne
    if
      i32.const 2
      call $proc_exit
    end

    global.get $FD_READ_IOBUF_PTR
    i32.load
  )

  (func $find_needle_page_unroll0 (param $needle i32) (param $ptr2page i32) (result i32)
    ;; result: 0 if not found, 1 if found

    (local $eptr i32)
    (local $cptr i32)

    (local $vn v128)

    local.get $ptr2page
    i32.const 65536
    i32.add
    local.set $eptr

    local.get $ptr2page
    local.set $cptr

    local.get $needle
    i32x4.splat
    local.set $vn

    loop
      local.get $eptr
      local.get $cptr
      i32.le_u
      if
        i32.const 0
        return
      end

      local.get $cptr
      v128.load
      local.get $vn
      i32x4.eq
      v128.any_true
      if
        i32.const 1
        return
      end

      local.get $cptr
      i32.const 16
      i32.add
      local.set $cptr

      br 0
    end

    unreachable
  )

  (func $find_needle_page_unroll8 (param $needle i32) (param $ptr2page i32) (result i32)
    ;; result: 0 if not found, 1 if found

    (local $eptr i32)
    (local $cptr i32)

    (local $vn v128)

    local.get $ptr2page
    i32.const 65536
    i32.add
    local.set $eptr

    local.get $ptr2page
    local.set $cptr

    local.get $needle
    i32x4.splat
    local.set $vn

    loop
      local.get $eptr
      local.get $cptr
      i32.le_u
      if
        i32.const 0
        return
      end

      ;; -- vec 0 --
      local.get $cptr
      v128.load offset=0
      local.get $vn
      i32x4.eq
      v128.any_true

      ;; -- vec 1 --
      local.get $cptr
      v128.load offset=16
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 2 --
      local.get $cptr
      v128.load offset=32
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 3 --
      local.get $cptr
      v128.load offset=48
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 4 --
      local.get $cptr
      v128.load offset=64
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 5 --
      local.get $cptr
      v128.load offset=80
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 6 --
      local.get $cptr
      v128.load offset=96
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      ;; -- vec 7 --
      local.get $cptr
      v128.load offset=112
      local.get $vn
      i32x4.eq
      v128.any_true
      i32.or

      i32.const 1
      i32.eq
      if
        i32.const 1
        return
      end

      local.get $cptr
      i32.const 128
      i32.add
      local.set $cptr

      br 0
    end

    unreachable
  )

  (func $find_needle_page (param $needle i32) (param $ptr2page i32) (result i32)
    local.get $needle
    local.get $ptr2page
    call $find_needle_page_unroll8
  )

  (func $find_needle_buf
    (param $needle i32)
    (param $ptr2buf i32)
    (param $len i32)

    (result i32)

    (local $cnt i32)
    (local $eptr i32)
    (local $cptr i32)

    ;; result: 0 if not found, 1 if found

    ;; compute the cnt
    local.get $len
    i32.const 2
    i32.shr_u
    local.tee $cnt

    ;; compute the end ptr
    i32.const 2
    i32.shl
    local.get $ptr2buf
    i32.add
    local.set $eptr

    local.get $ptr2buf
    local.set $cptr

    loop
      local.get $eptr
      local.get $cptr
      i32.le_u
      if
        i32.const 0
        return
      end

      local.get $cptr
      i32.load
      local.get $needle
      i32.eq
      if
        i32.const 1
        return
      end

      local.get $cptr
      i32.const 4
      i32.add
      local.set $cptr

      br 0
    end

    unreachable
  )

  (func $io_find_needle (param $needle i32)
    (local $bytes_read i32)

    loop
      global.get $FD_READ_IOBUF_PTR
      global.get $STDIN
      global.get $FD_READ_IOVEC_PTR
      global.get $FD_READ_BREAD_PTR
      call $io_fd2page_full_try
      local.tee $bytes_read
      i32.eqz
      ;; exit on eof
      if
        i32.const 1
        call $proc_exit
        return
      end

      local.get $bytes_read
      i32.const 65536
      i32.eq
      if
        local.get $needle
        global.get $FD_READ_IOBUF_PTR
        call $find_needle_page
        i32.const 1
        i32.eq
        ;; exit if found
        if
          i32.const 0
          call $proc_exit
        end
      else
        local.get $needle
        global.get $FD_READ_IOBUF_PTR
        local.get $bytes_read
        call $find_needle_buf
        i32.const 1
        i32.eq
        ;; exit if found
        if
          i32.const 0
          call $proc_exit
        end
      end

      br 0
    end

    unreachable
  )

  (func $main (export "_start")
    (local $needle i32)
    call $io_stdin2int32le
    local.tee $needle

    call $io_find_needle
  )

)
