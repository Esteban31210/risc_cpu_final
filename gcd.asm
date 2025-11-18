ldpid   0
movi    R1, 48
movi    R2, 18
beq     R1, R2, 14
blt     R1, R2, 5
sub     R1, R1, R2
j       10
sub     R2, R2, R1
j       10
sw      R1, R0, 10
halt