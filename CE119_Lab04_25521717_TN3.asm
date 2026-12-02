
.data
# 5 cap kiem thu divu_sw / divu (Bang 14)
div_pairs:  .word 100, 7
            .word 0xFFFFFFFF, 10
            .word 7, 10
            .word 25521717, 10
            .word 12345, 0

# 6 gia tri kiem thu utoa 
utoa_vals:  .word 0, 7, 10, 0xFFFFFFFF, 25521717, 1000000007

# 3 gia tri kiem chung Cau 3.3 
c33_vals:   .word 0xFFFFFFFF, 25521717, 9

sep_slash:  .asciiz " / "
newline:    .asciiz "\n"
buf:        .space 16               # vung dem chuoi thap phan (>= 11 byte)

.text
.globl main

# Chuc nang thanh ghi:
#   $s0: con tro duyet mang kiem thu (div_pairs, utoa_vals, c33_vals)
#   $s1: bien dem so phan tu con lai cua vong lap
#   $s2: luu gia tri A (hoac x dang test)
#   $s3: luu gia tri B (hoac hang so 0xCCCCCCCD o Cau 3.3)

main:
        # Kiem thu divu_sw / divu 
        la    $s0, div_pairs        # $s0 con tro
        li    $s1, 5                # $s1 = 5 cap
div_loop:
        lw    $s2, 0($s0)           # $s2 = so bi chia A
        lw    $s3, 4($s0)           # $s3 = so chia B

        # divu_sw (phan mem)
        move  $a0, $s2
        move  $a1, $s3
        jal   divu_sw               # $v0 = thuong, $v1 = so du
        move  $a0, $v0
        move  $a1, $v1
        jal   print_pair

        # divu (phan cung)
        divu  $s2, $s3              # LO = thuong, HI = so du
        mflo  $a0
        mfhi  $a1
        jal   print_pair

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, div_loop

        #  Kiem thu utoa 
        la    $s0, utoa_vals        # $s0 tro toi mang 6 gia tri
        li    $s1, 6                # $s1 = 6 
ut_test_loop:
        lw    $s2, 0($s0)           # $s2 = gia tri khong dau can doi
        move  $a0, $s2
        la    $a1, buf
        jal   utoa                  # doi sang chuoi ASCII trong buf

        li    $v0, 4                # in chuoi do utoa tao
        la    $a0, buf
        syscall

        li    $v0, 4                
        la    $a0, sep_slash
        syscall

        li    $v0, 36               # syscall 36: in so khong dau de doi chieu
        move  $a0, $s2
        syscall

        li    $v0, 4               
        la    $a0, newline
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        bne   $s1, $zero, ut_test_loop

        # Chia 10 bang nhan nghich dao 0xCCCCCCCD 
        la    $s0, c33_vals         # $s0 tro toi mang 3 gia tri (2^32-1, N, 9)
        li    $s1, 3                # $s1 = 3 gia tri
        li    $s3, 0xCCCCCCCD       # $s3 = ceil(2^35 / 10)
c33_loop:
        lw    $s2, 0($s0)           # $s2 = x
        multu $s2, $s3              # (HI, LO) = x * 0xCCCCCCCD
        mfhi  $a0                   # lay 32 bit cao
        srl   $a0, $a0, 3           # dich phai them 3 bit -> x / 10
        li    $v0, 36               # in thuong dang khong dau
        syscall

        li    $v0, 4
        la    $a0, newline
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        bne   $s1, $zero, c33_loop

        li    $v0, 10               
        syscall

# THU TUC: divu_sw (thu tuc la, chia khong dau 32-bit, dung 33 buoc)
# Muc dich: Giai thuat chia trong slide, khong dung div/divu
# Tham so: $a0 = so bi chia, $a1 = so chia (khong dau)
# Tra ve: $v0 = thuong, $v1 = so du
#            (Chia cho 0: $v0 = 0xFFFFFFFF, $v1 = $a0)
# Chuc nang thanh ghi:
#   $t0, $t1: nua thap ($t0) va nua cao ($t1) cua So du 64-bit
#   $t2, $t3: nua thap ($t2) va nua cao ($t3) cua So chia 64-bit
#   $t4: bien dem so buoc lap 
#   $t5: bien tam (so sanh 64-bit, bit muon khi tru, bit dich phai)

divu_sw:
        bne   $a1, $zero, du_start  # neu so chia != 0 -> bat dau chia
        li    $v0, -1               # chia cho 0: thuong = 0xFFFFFFFF
        move  $v1, $a0              # chia cho 0: so du = so bi chia
        jr    $ra
du_start:
        move  $t0, $a0              # So du_lo = so bi chia
        move  $t1, $zero            # So du_hi = 0
        move  $t2, $zero            # So chia_lo = 0
        move  $t3, $a1              # So chia_hi = so chia
        move  $v0, $zero            # Thuong = 0
        li    $t4, 33               # 33 buoc lap
du_loop:
        sll   $v0, $v0, 1           # dich trai Thuong 1 bit
        sltu  $t5, $t1, $t3         # So du < So chia ?
        bne   $t5, $zero, du_next   # neu SoDu_hi < SoChia_hi -> khong tru
        bne   $t1, $t3, du_sub      # neu SoDu_hi > SoChia_hi -> tru
        sltu  $t5, $t0, $t2         # nua cao bang nhau -> so sanh nua thap
        bne   $t5, $zero, du_next   # neu SoDu_lo < SoChia_lo -> khong tru
du_sub:
        sltu  $t5, $t0, $t2         # $t5 = bit muon tu nua thap
        subu  $t0, $t0, $t2         # SoDu_lo -= SoChia_lo
        subu  $t1, $t1, $t3         # SoDu_hi -= SoChia_hi
        subu  $t1, $t1, $t5         # SoDu_hi -= bit muon
        ori   $v0, $v0, 1           # dat bit 0 cua Thuong = 1
du_next:
        sll   $t5, $t3, 31          # lay bit 0 cua SoChia_hi dua len bit 31
        srl   $t2, $t2, 1           # dich phai SoChia_lo 1 bit
        or    $t2, $t2, $t5         # noi bit vao bit 31 cua SoChia_lo
        srl   $t3, $t3, 1           # dich phai SoChia_hi 1 bit
        addiu $t4, $t4, -1          # dem--
        bne   $t4, $zero, du_loop   # lap du 33 buoc
        move  $v1, $t0              
        jr    $ra

# THU TUC: utoa (thu tuc long nhau, doi so khong dau sang chuoi thap phan)
# Tham so: $a0 = gia tri khong dau, $a1 = dia chi vung dem (>= 11 byte)
# Tra ve: $v0 = so chu so; chuoi ket thuc bang byte 0
# Khung ngan xep (16 byte): 12($sp)=$ra, 8($sp)=$s0, 4($sp)=$s1, 0($sp)=$s2
# Chuc nang thanh ghi:
#   $s0: gia tri thuong con lai sau moi lan chia 10
#   $s1: dia chi dau vung dem
#   $s2: so chu so da ghi vao vung dem
#   $t0: ky tu ASCII ('0' + so du)
#   $t1: dia chi byte buf[$s2]

utoa:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)
        move  $s0, $a0
        move  $s1, $a1
        move  $s2, $zero
ut_loop:                            
        move  $a0, $s0
        li    $a1, 10
        jal   divu_sw               # $v0 = $s0 / 10, $v1 = $s0 % 10
        move  $s0, $v0
        addiu $t0, $v1, 48          # '0' + chu so
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)           # ghi chu so vao buf
        addiu $s2, $s2, 1
        bne   $s0, $zero, ut_loop
        addu  $t1, $s1, $s2
        sb    $zero, 0($t1)         # ghi byte '\0' ket thuc chuoi
        move  $a0, $s1
        move  $a1, $zero            # l = 0
        addiu $a2, $s2, -1          # r = so chu so - 1
        jal   rev_range             # dao nguoc chuoi (thu tuc LAB 03)
        move  $v0, $s2              # tra ve so chu so
        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra


# THU TUC: utoa_hw (Buoc 3.4 - ban sao cua utoa dung lenh divu phan cung)
# Chuc nang thanh ghi: giong utoa, them $t2 = 10 (cho lenh divu 2 toan hang)

utoa_hw:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)
        move  $s0, $a0
        move  $s1, $a1
        move  $s2, $zero
        li    $t2, 10               # hang so chia 10
uthw_loop:
        divu  $s0, $t2              # LO = $s0 / 10, HI = $s0 % 10
        mflo  $s0
        mfhi  $t0
        addiu $t0, $t0, 48
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, uthw_loop
        addu  $t1, $s1, $s2
        sb    $zero, 0($t1)
        move  $a0, $s1
        move  $a1, $zero
        addiu $a2, $s2, -1
        jal   rev_range
        move  $v0, $s2
        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra

# THU TUC: rev_range (tai su dung tu LAB 03)
# Tham so: $a0 = dia chi chuoi, $a1 = chi so trai l, $a2 = chi so phai r
# Thanh ghi: $t0=&buf[l], $t1=&buf[r], $t2=buf[l], $t3=buf[r]

rev_range:
rev_loop:
        bge   $a1, $a2, rev_done
        addu  $t0, $a0, $a1
        addu  $t1, $a0, $a2
        lbu   $t2, 0($t0)
        lbu   $t3, 0($t1)
        sb    $t3, 0($t0)
        sb    $t2, 0($t1)
        addiu $a1, $a1, 1
        addiu $a2, $a2, -1
        j     rev_loop
rev_done:
        jr    $ra

# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac

print_pair:
        move  $t9, $a1
        li    $v0, 34
        syscall
        li    $a0, 32
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 34
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall
        jr    $ra
