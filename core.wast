(module

  (memory 2)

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

  (func $t0a (export "t0a_find_needle_buf_empty") (result i32)
    i32.const 0 ;; dummy
    i32.const 0 ;; dummy
    i32.const 0
    call $find_needle_buf
    i32.const 0
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t0b (export "t0b_find_needle_buf_single") (result i32)
    i32.const 0x0001_0000
    i32.const 42
    i32.store

    i32.const 42
    i32.const 0x0001_0000
    i32.const 4
    call $find_needle_buf
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t0c (export "t0c_find_needle_buf_multi") (result i32)
    i32.const 0x0001_0000
    v128.const i32x4 0 1 2 3
    v128.store

    i32.const 2
    i32.const 0x0001_0000
    i32.const 16
    call $find_needle_buf
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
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

  (func $t10 (export "t10_find_needle_page_single") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 0x0001_0000
    i32.const 42
    i32.store

    i32.const 42
    i32.const 0x0001_0000
    call $find_needle_page
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t11 (export "t11_find_needle_page_single_vec") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 0x0001_0000
    v128.const i32x4 0 1 2 43
    v128.store

    i32.const 43
    i32.const 0x0001_0000
    call $find_needle_page
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
  )

)

(assert_return (invoke "t0a_find_needle_buf_empty") (i32.const 0))
(assert_return (invoke "t0b_find_needle_buf_single") (i32.const 0))
(assert_return (invoke "t0c_find_needle_buf_multi") (i32.const 0))

(assert_return (invoke "t10_find_needle_page_single") (i32.const 0))
(assert_return (invoke "t11_find_needle_page_single_vec") (i32.const 0))
