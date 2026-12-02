
.data
# 5 cap (A,B) cua Bang 10 voi N = 25521717
pairs:  .word 0xFFFFFFFF, 0xFFFFFFFF
        .word 0x80000000, 0x80000000
        .word 0x7FFFFFFF, 0x80000000
        .word 25521717, 25521717
        .word -25521717, 25521717

.text
.globl main

# Chuc nang thanh ghi:
#   $s0: con tro duyet mang pairs
#   $s1: bien dem so cap con lai
#   $s2: luu gia tri toan hang A 
#   $s3: luu gia tri toan hang B 
#   $a0,$a1 : truyen tham so (A,B) cho thu tuc nhan va (HI, LO) cho print_pair
#   $v0,$v1 : nhan LO ($v0) va HI ($v1) tu multu_sw / mult_sw

main:
        la    $s0, pairs        # $s0 tro toi dau mang 5 cap kiem thu
        li    $s1, 5            # $s1 = 5 
tn2_loop:
        lw    $s2, 0($s0)       # $s2 = A
        lw    $s3, 4($s0)       # $s3 = B

        # multu_sw (phan mem, khong dau)
        move  $a0, $s2
        move  $a1, $s3
        jal   multu_sw              # tra ve $v1 = HI, $v0 = LO
        move  $a0, $v1              # print_pair nhan (cao, thap)
        move  $a1, $v0
        jal   print_pair

        # multu (phan cung, khong dau)
        multu $s2, $s3              # (HI, LO) = A * B khong dau
        mfhi  $a0                   # lay HI vao $a0
        mflo  $a1                   # lay LO vao $a1
        jal   print_pair

        # mult_sw (phan mem, co dau)
        move  $a0, $s2
        move  $a1, $s3
        jal   mult_sw               # tra ve $v1 = HI, $v0 = LO
        move  $a0, $v1
        move  $a1, $v0
        jal   print_pair

        # mult (phan cung, co dau) de doi chieu
        mult  $s2, $s3              # (HI, LO) = A * B co dau
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        addiu $s0, $s0, 8           # next pair
        addiu $s1, $s1, -1          # dem--
        bne   $s1, $zero, tn2_loop

        li    $v0, 10               
        syscall

# Thu tuc: multu_sw (thu tuc la, nhan khong dau 32 x 32 -> 64 bit)
# Muc dich: Giai thuat dich-cong 32 vong (khong dung mult/multu/mul)
# Tham so: $a0 = so bi nhan, $a1 = so nhan (khong dau)
# Tra ve: $v0 = 32 bit thap cua tich (LO), $v1 = 32 bit cao cua tich (HI)
# Chuc nang thanh ghi:
#   $t0: 32 bit thap cua thanh ghi so bi nhan 64bit
#   $t1: 32 bit cao cua thanh ghi so bi nhan 64bit
#   $t2: bien dem vong lap 
#   $t3: bien tam (bit 0 so nhan, bit nho C khi cong 64bit, bit 31 khi dich)

multu_sw:
        move  $t0, $a0              # nua thap so bi nhan = $a0
        move  $t1, $zero            # nua cao so bi nhan = 0
        move  $v0, $zero            # nua thap tich = 0
        move  $v1, $zero            # nua cao tich = 0
        li    $t2, 32               # $t2 = 32 vong lap
mu_loop:
        andi  $t3, $a1, 1           # kiem tra b[0]
        beq   $t3, $zero, mu_shift  # neu b[0] == 0, gi? nguyen tich
        addu  $v0, $v0, $t0         # tich_lo += SBN_lo
        sltu  $t3, $v0, $t0         # $t3 = bit nho C tu nua thap 
        addu  $v1, $v1, $t1         # tich_hi += SBN_hi
        addu  $v1, $v1, $t3         # tich_hi += C
mu_shift:
        srl   $t3, $t0, 31          # lay bit 31 cua SBN_lo truoc khi dich
        sll   $t1, $t1, 1           # dich trai SBN_hi 1 bit
        or    $t1, $t1, $t3         # chuyen bit 31 cua SBN_lo len bit 0 cua SBN_hi
        sll   $t0, $t0, 1           # dich trai SBN_lo 1 bit
        srl   $a1, $a1, 1           # dich phai so nhan 1 bit
        addiu $t2, $t2, -1          # dem--
        bne   $t2, $zero, mu_loop   # lap du 32 vong
        jr    $ra

# Thu tuc: mult_sw (thu tuc long nhau, nhan co dau 32 x 32 -> 64 bit)
# Muc dich: Tach dau, goi multu_sw tren tri tuyet doi, doi dau tich 64-bit neu am.
# Tham so: $a0 = A (co dau), $a1 = B (co dau)
# Tra ve: $v0 = LO, $v1 = HI
# Khung ngan xep: 4($sp) = $ra, 0($sp) = $s0
# Chuc nang thanh ghi:
# $s0 : luu (A XOR B) -> bit 31 = 1 neu A va B trai dau (tich am)

mult_sw:
        addiu $sp, $sp, -8          # cap phat ngan xep
        sw    $ra, 4($sp)           
        sw    $s0, 0($sp)           
        xor   $s0, $a0, $a1         # bit 31 cua $s0 luu dau cua tich
        bgez  $a0, ms_a             # neu A >= 0 -> giu nguyen
        subu  $a0, $zero, $a0       # |A| 
ms_a:   bgez  $a1, ms_b             # neu B >= 0 -> giu nguyen
        subu  $a1, $zero, $a1       # |B|
ms_b:   jal   multu_sw              # |A| * |B| -> ($v1:$v0)
        bgez  $s0, ms_done          
        nor   $v0, $v0, $zero       # bu 2 cho so 64bit
        nor   $v1, $v1, $zero
        addiu $v0, $v0, 1           # cong 1 vao nua thap
        bne   $v0, $zero, ms_done   # nua thap != 0 -> khong co nho
        addiu $v1, $v1, 1           # nua thap == 0 -> +1 nua cao
ms_done:
        lw    $s0, 0($sp)           
        lw    $ra, 4($sp)           
        addiu $sp, $sp, 8          
        jr    $ra

#----------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
#----------------------------------------------------------------
print_pair:
        move  $t9, $a1
        li    $v0, 34               # in so nguyen dang hex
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
