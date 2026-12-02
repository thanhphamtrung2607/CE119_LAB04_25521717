
.data
# 5 cap kiem thu chia co dau theo Bang 16
mr_pairs:   .word 7,          2
            .word -7,         2
            .word 7,         -2
            .word -7,        -2
            .word 0x80000000, -1

# Cac gia tri kiem thu itoa (gom gia tri bien -2147483648, 0, -N, N)
itoa_vals:  .word 0x80000000, 0, -25521717, 25521717

lbl_sw:     .asciiz "div_sw: "
lbl_hw:     .asciiz " | div: "
sep_comma:  .asciiz ", "
lbl_itoa:   .asciiz "itoa: "
newline:    .asciiz "\n"
buf:        .space 16               # vung dem >= 12 byte (du cho "-2147483648\0")

.text
.globl main


# Chuc nang thanh ghi:
#   $s0: con tro duyet mang mr_pairs / itoa_vals
#   $s1: bien dem so phan tu con lai
#   $s2: toan hang A (hoac gia tri dang test itoa)
#   $s3: toan hang B
#   $s4: luu tam thuong / so du de in

main:
        #  Doi chieu div_sw va div 
        la    $s0, mr_pairs
        li    $s1, 5
mr_loop:
        lw    $s2, 0($s0)           # $s2 = A
        lw    $s3, 4($s0)           # $s3 = B

        # Goi div_sw va in dang thap phan: "div_sw: Q, R"
        move  $a0, $s2
        move  $a1, $s3
        jal   div_sw                # $v0 = thuong, $v1 = so du
        move  $s4, $v1              # cat so du vao $s4
        move  $t8, $v0              # cat thuong vao $t8

        li    $v0, 4
        la    $a0, lbl_sw
        syscall
        li    $v0, 1               
        move  $a0, $t8
        syscall
        li    $v0, 4
        la    $a0, sep_comma
        syscall
        li    $v0, 1
        move  $a0, $s4
        syscall

        # Goi lenh div phan cung va in: " | div: Q, R"
        div   $s2, $s3              # LO = thuong, HI = so du
        mflo  $t8
        mfhi  $s4

        li    $v0, 4
        la    $a0, lbl_hw
        syscall
        li    $v0, 1
        move  $a0, $t8
        syscall
        li    $v0, 4
        la    $a0, sep_comma
        syscall
        li    $v0, 1
        move  $a0, $s4
        syscall
        li    $v0, 4
        la    $a0, newline
        syscall

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, mr_loop

        # Kiem thu itoa (gom -2147483648) 
        la    $s0, itoa_vals
        li    $s1, 4
it_test_loop:
        lw    $a0, 0($s0)           # nap gia tri co dau can doi
        la    $a1, buf
        jal   itoa                  # doi sang chuoi trong buf

        li    $v0, 4
        la    $a0, lbl_itoa
        syscall
        li    $v0, 4
        la    $a0, buf
        syscall
        li    $v0, 4
        la    $a0, newline
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        bne   $s1, $zero, it_test_loop

        li    $v0, 10               
        syscall


# THU TUC: div_sw (chia co dau 32-bit, goi divu_sw)
# Tham so: $a0 = so bi chia (co dau), $a1 = so chia (co dau)
# Tra ve: $v0 = thuong (co dau), $v1 = so du (cung dau voi $a0)
# Khung ngan xep (12 byte): 8($sp)=$ra, 4($sp)=$s0, 0($sp)=$s1
# Chuc nang thanh ghi:
#   $s0: luu so bi chia goc (de xac dinh dau so du va thuong)
#   $s1: luu so chia goc (de xac dinh dau thuong)
#   $t0: luu ($s0 XOR $s1) -> bit 31 = 1 neu thuong mang dau am

div_sw:
        addiu $sp, $sp, -12
        sw    $ra, 8($sp)
        sw    $s0, 4($sp)
        sw    $s1, 0($sp)
        move  $s0, $a0              # cat so bi chia 
        move  $s1, $a1              # cat so chia 
        bgez  $a0, ds_a
        subu  $a0, $zero, $a0       # |so bi chia| 
ds_a:   bgez  $a1, ds_b
        subu  $a1, $zero, $a1       # |so chia|
ds_b:   jal   divu_sw               # chia khong dau: $v0=|Q|, $v1=|R|
        xor   $t0, $s0, $s1         # kiem tra 2 toan hang co trai dau khong
        bgez  $t0, ds_r
        subu  $v0, $zero, $v0       # trai dau -> doi dau thuong
ds_r:   bgez  $s0, ds_done          # so du cung dau voi so bi chia goc ($s0)
        subu  $v1, $zero, $v1
ds_done:
        lw    $s1, 0($sp)
        lw    $s0, 4($sp)
        lw    $ra, 8($sp)
        addiu $sp, $sp, 12
        jr    $ra


# THU TUC: itoa (doi so nguyen co dau 32-bit sang chuoi ASCII)
# Tham so: $a0 = gia tri co dau, $a1 = dia chi vung dem (>= 12 byte)
# Tra ve: $v0 = tong do dai chuoi (tinh ca dau '-' neu am)
# Khung ngan xep (8 byte): 4($sp)=$ra, 0($sp)=$s0
# Chuc nang thanh ghi:
#   $s0: danh dau so am (1 neu am, 0 neu khong am)
#   $t0: ma ASCII ky tu '-' (45)

itoa:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)
        move  $s0, $zero
        bgez  $a0, it_pos           # neu >= 0 -> goi utoa
        li    $t0, 45               # ky tu '-'
        sb    $t0, 0($a1)           # ghi '-' vao dau chuoi
        addiu $a1, $a1, 1           # dem++
        subu  $a0, $zero, $a0      
        li    $s0, 1
it_pos: jal   utoa                  # doi phan tri tuyet doi sang chuoi
        addu  $v0, $v0, $s0         # tong do dai = so chu so + dau '-'
        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

divu_sw:
        bne   $a1, $zero, du_start
        li    $v0, -1
        move  $v1, $a0
        jr    $ra
du_start:
        move  $t0, $a0
        move  $t1, $zero
        move  $t2, $zero
        move  $t3, $a1
        move  $v0, $zero
        li    $t4, 33
du_loop:
        sll   $v0, $v0, 1
        sltu  $t5, $t1, $t3
        bne   $t5, $zero, du_next
        bne   $t1, $t3, du_sub
        sltu  $t5, $t0, $t2
        bne   $t5, $zero, du_next
du_sub:
        sltu  $t5, $t0, $t2
        subu  $t0, $t0, $t2
        subu  $t1, $t1, $t3
        subu  $t1, $t1, $t5
        ori   $v0, $v0, 1
du_next:
        sll   $t5, $t3, 31
        srl   $t2, $t2, 1
        or    $t2, $t2, $t5
        srl   $t3, $t3, 1
        addiu $t4, $t4, -1
        bne   $t4, $zero, du_loop
        move  $v1, $t0
        jr    $ra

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
        jal   divu_sw
        move  $s0, $v0
        addiu $t0, $v1, 48
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, ut_loop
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

#----------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
#----------------------------------------------------------------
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
