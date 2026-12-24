// The fonts and pictures, inside the program: it must run before any disk is there.
.macro asset name, file
.global \name
.global \name\()_end
.balign 16
\name:
.incbin "\file"
\name\()_end:
.byte 0
.endm
.section .rodata
asset f_medium, "BarlowSemiCondensed-Medium.ttf"
asset f_semibold, "BarlowSemiCondensed-SemiBold.ttf"
asset p_bowl, "bowl.png"
asset p_gold, "gold.png"
asset p_shine, "shine.png"
asset p_when, "when.png"
.section .note.GNU-stack,"",%progbits
