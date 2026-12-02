
.data
# 5 cap (A,B) theo bang 5
pairs:      .word 0x7FFFFFFF, 0x00000001
            .word 0xFFFFFFFF, 0x00000001
            .word 0x80000000, 0x80000000
            .word 0x00000001, 0x00000002
            .word 0xFFFF0000, 0x0000FFFF

.text
.globl main

# Chuc nang thanh ghi:
#   $s0: con tro duyet mang pairs
#   $s1: bien dem so cap con lai 
#   $a0: truyen A cho add_flags, sau do truyen tong cho print_pair
#   $a1: truyen B cho add_flags, sau do truyen ma co (C + 2V) cho print_pair
#   $v0: nhan tong tu add_flags; dung chon syscall 10 khi ket thuc
#   $v1: nhan ma co C + 2V tu add_flags

main:
        la    $s0, pairs            # $s0 tro toi dau mang 5 cap (A,B)
        li    $s1, 5                # $s1 = 5 cap can kiem thu
tn1_loop:
        lw    $a0, 0($s0)           
        lw    $a1, 4($s0)           
        jal   add_flags             # goi add_flags -> $v0 = A+B, $v1 = C + 2V
        move  $a0, $v0              
        move  $a1, $v1              
        jal   print_pair            # in 
        addiu $s0, $s0, 8           # nhay sang cap tiep theo 
        addiu $s1, $s1, -1          # giam bien dem
        bne   $s1, $zero, tn1_loop  # lap lai neu van con cap

        li    $v0, 10              
        syscall

# Thu tuc: add_flags (thu tuc la, khong re nhanh, khong add/addi/sub, 9 lenh)
# Muc dich: cong 2 so 32-bit va tinh co nho C (khong dau) + co tran V (co dau).
# Tham so: $a0 = A, $a1 = B
# Tra ve: $v0 = 32 bit thap cua A + B
#         $v1 = C + 2*V (0, 1, 2 hoac 3)
# Chuc nang thanh ghi:
#   $t0: luu co nho C 
#   $t1: luu (A XOR tong), xong AND voi $t2, sau do trich bit 31 va tinh 2*V
#   $t2: luu (B XOR tong)

add_flags:
        addu  $v0, $a0, $a1         # $v0 = A + B 
        sltu  $t0, $v0, $a0         # $t0 = C = 1 khi tong khong dau < A
        xor   $t1, $a0, $v0         # bit 31 cua $t1 = 1 neu A khac dau tong
        xor   $t2, $a1, $v0         # bit 31 cua $t2 = 1 neu B khac dau tong
        and   $t1, $t1, $t2         # bit 31 = 1 khi A, B cung dau nhung khac dau tong
        srl   $t1, $t1, 31          
        sll   $t1, $t1, 1           # 2*V
        or    $v1, $t0, $t1         # $v1 = C + 2*V
        jr    $ra                   

#----------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
#----------------------------------------------------------------
print_pair:
        move  $t9, $a1
        li    $v0, 34               # in so nguyen dang hex
        syscall
        li    $a0, 32               # dau cach
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 34
        syscall
        li    $a0, 10               # xuong dong
        li    $v0, 11
        syscall
        jr    $ra
