; Felipe Kenji Tamagawa Cochofel
; Roberto Rivoli Gomes Júnior
; RCC (0x40021000)

RCC_CFGR        EQU 0x40021000+0x04
RCC_APB2ENR     EQU 0x40021000+0x18
RCC_APB1ENR     EQU 0x40021000+0x1C

; AFIO (0x40010000)
AFIO_MAPR       EQU 0x40010000+0x04

; GPIOA (0x40010800) - LCD, LEDs (ld1-ld3) e SW8, SW9, SW14
GPIOA_CRL       EQU 0x40010800
GPIOA_CRH       EQU 0x40010800+0x04
GPIOA_IDR       EQU 0x40010800+0x08
GPIOA_ODR       EQU 0x40010800+0x0C

; GPIOB (0x40010C00) - Buzzer (PB0/TIM3_CH3), Pot (PB1/ADC1_IN9) e Teclas
GPIOB_CRL       EQU 0x40010C00
GPIOB_CRH       EQU 0x40010C00+0x04
GPIOB_IDR       EQU 0x40010C00+0x08

; GPIOC (0x40011000) - SW15 (PC15), SW16 (PC14), SW17 (PC13)
GPIOC_CRH       EQU 0x40011000+0x04
GPIOC_IDR       EQU 0x40011000+0x08

; TIM2 (0x40000000) - Atrasos precisos (tick = 1 us @ 72 MHz)
TIM2_CR1        EQU 0x40000000
TIM2_SR         EQU 0x40000000+0x10
TIM2_EGR        EQU 0x40000000+0x14
TIM2_CNT        EQU 0x40000000+0x24
TIM2_PSC        EQU 0x40000000+0x28
TIM2_ARR        EQU 0x40000000+0x2C

; TIM3 (0x40000400) - PWM em hardware no canal 3 (PB0 - Buzzer)
TIM3_CR1        EQU 0x40000400
TIM3_EGR        EQU 0x40000400+0x14
TIM3_CCMR2      EQU 0x40000400+0x1C
TIM3_CCER       EQU 0x40000400+0x20
TIM3_CNT        EQU 0x40000400+0x24
TIM3_PSC        EQU 0x40000400+0x28
TIM3_ARR        EQU 0x40000400+0x2C
TIM3_CCR3       EQU 0x40000400+0x3C

; ADC1 (0x40012400) - Leitura do potenciometro (PB1 = Canal 9)
ADC1_SR         EQU 0x40012400
ADC1_CR2        EQU 0x40012400+0x08
ADC1_SMPR2      EQU 0x40012400+0x10
ADC1_SQR1       EQU 0x40012400+0x2C
ADC1_SQR3       EQU 0x40012400+0x34
ADC1_DR         EQU 0x40012400+0x4C

LCD_EN          EQU 0x1000  ; PA12
LCD_RS          EQU 0x8000  ; PA15
LCD_MASK        EQU 0x9960

HAB_APB2        EQU 0x0000021D  ; ADC1(9)+IOPC(4)+IOPB(3)+IOPA(2)+AFIO(0)
HAB_APB1        EQU 0x00000003
JTAG_GPIO       EQU 0x02000000  ; SWJ_CFG=010: JTAG off, SWD on

; Area de Dados em SRAM
                AREA    dados, DATA, READWRITE, ALIGN=2
var_oitava      SPACE   4
var_timbre      SPACE   4
var_musica      SPACE   4  ; Opcao selecionada no menu SW12: 0 a 7
var_arpejo      SPACE   4
var_rec_len     SPACE   4
var_rng         SPACE   4
buf_rec         SPACE   68
buf_genius      SPACE   36

; Area de Codigo em Flash
                PRESERVE8
                THUMB
                AREA    codigo, CODE, READONLY, ALIGN=2
                EXPORT  __main

; Programa principal
__main
                BL      config_inicial
                BL      atualiza_lcd

loop_principal
                BL      identifica_tecla
                CMP     R0,#0
                BEQ     loop_principal

                CMP     R0,#17
                BEQ     eh_melodia  ; Codigo 17 -> SW12 (melodia programada)

                CMP     R0,#5
                BLT     eh_controle  ; Codigos 1..4 -> SW1..SW4 (escala/timbre)

                BL      toca_nota
                B       loop_principal

eh_melodia
                BL      menu_melodias
                BL      atualiza_lcd
                B       loop_principal

eh_controle
                BL      atualiza_escala_timbre
                BL      atualiza_lcd
                B       loop_principal

; Configuracoes iniciais de clocks, GPIO, TIM2, TIM3 (PWM), ADC1 e LCD
config_inicial
                PUSH    {R0,R1,R2,R3,R4,LR}

                LDR     R1,=RCC_CFGR
                LDR     R0,[R1]
                BIC     R0,R0,#0x0000C000
                AND     R2,R0,#0x0C
                CMP     R2,#0x08
                BNE     cfg_clk_8mhz
                ORR     R0,R0,#0x00008000  ; ADCPRE = /6 (72 MHz / 6 = 12 MHz)
                MOV     R3,#71
                MOV     R4,#17
                B       cfg_clk_grava
cfg_clk_8mhz
                MOV     R3,#7
                MOV     R4,#1
cfg_clk_grava
                STR     R0,[R1]

                LDR     R1,=RCC_APB2ENR
                LDR     R0,[R1]
                LDR     R2,=HAB_APB2
                ORR     R0,R0,R2
                STR     R0,[R1]

                LDR     R1,=RCC_APB1ENR
                LDR     R0,[R1]
                ORR     R0,R0,#HAB_APB1
                STR     R0,[R1]

                LDR     R1,=AFIO_MAPR
                LDR     R0,=JTAG_GPIO
                STR     R0,[R1]

                LDR     R1,=GPIOA_CRL
                LDR     R0,=0x43344333
                STR     R0,[R1]
                LDR     R1,=GPIOA_CRH
                LDR     R0,=0x34433443
                STR     R0,[R1]

                LDR     R1,=GPIOB_CRL
                LDR     R0,=0x4444440B
                STR     R0,[R1]
                LDR     R1,=GPIOB_CRH
                LDR     R0,=0x44444444
                STR     R0,[R1]

                LDR     R1,=GPIOC_CRH
                LDR     R0,=0x44444444
                STR     R0,[R1]

                LDR     R1,=TIM2_CR1
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=TIM2_PSC
                STR     R3,[R1]
                LDR     R1,=TIM2_EGR
                MOV     R0,#1
                STR     R0,[R1]
                LDR     R1,=TIM2_SR
                MOV     R0,#0
                STR     R0,[R1]

                LDR     R1,=TIM3_CR1
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=TIM3_PSC
                STR     R4,[R1]
                LDR     R1,=TIM3_CCMR2
                MOV     R0,#0x0068  ; OC3M=110 (PWM1), OC3PE=1 (preload)
                STR     R0,[R1]
                LDR     R1,=TIM3_CCER
                MOV     R0,#0x0100
                STR     R0,[R1]
                LDR     R1,=TIM3_ARR
                LDR     R0,=15288
                STR     R0,[R1]
                LDR     R1,=TIM3_CCR3
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=TIM3_EGR
                MOV     R0,#1
                STR     R0,[R1]
                LDR     R1,=TIM3_CR1
                MOV     R0,#0x0081
                STR     R0,[R1]

                LDR     R1,=ADC1_SMPR2
                LDR     R0,=0x38000000
                STR     R0,[R1]
                LDR     R1,=ADC1_SQR1
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=ADC1_SQR3
                MOV     R0,#9  ; SQ1=9 (canal 9 = PB1)
                STR     R0,[R1]
                LDR     R1,=ADC1_CR2
                LDR     R0,=0x001E0001  ; EXTTRIG=1, EXTSEL=111 (SWSTART), ADON=1
                STR     R0,[R1]

                MOV     R0,#10
                BL      delay_us

                LDR     R1,=ADC1_CR2
                LDR     R0,[R1]
                ORR     R0,R0,#0x08
                STR     R0,[R1]
adc_wait_rstcal
                LDR     R0,[R1]
                TST     R0,#0x08
                BNE     adc_wait_rstcal

                ORR     R0,R0,#0x04
                STR     R0,[R1]
adc_wait_cal
                LDR     R0,[R1]
                TST     R0,#0x04
                BNE     adc_wait_cal

                LDR     R1,=var_oitava
                MOV     R0,#3  ; Oitava 3 = 261,63 Hz (Tabela 1 oitava 1)
                STR     R0,[R1]
                LDR     R1,=var_timbre
                MOV     R0,#5
                STR     R0,[R1]
                LDR     R1,=var_musica
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=var_arpejo
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=var_rec_len
                MOV     R0,#0
                STR     R0,[R1]
                LDR     R1,=buf_rec
                MOV     R0,#0xFF
                STRB    R0,[R1]
                LDR     R1,=var_rng
                LDR     R0,=0x12345678
                STR     R0,[R1]

                MOV     R0,#0
                BL      atualiza_leds

                BL      lcd_init

                POP     {R0,R1,R2,R3,R4,LR}
                BX      LR
                LTORG

; Atraso em microssegundos (R0 = us) via TIM2
delay_us
                PUSH    {R0,R1,R2,LR}
                CMP     R0,#0
                BEQ     delay_us_fim
                SUBS    R0,R0,#1
                IT      EQ
                MOVEQ   R0,#1  ; RM0008: ARR=0 bloqueia o contador TIM2
                LDR     R1,=TIM2_ARR
                STR     R0,[R1]
                LDR     R1,=TIM2_CNT
                MOV     R2,#0
                STR     R2,[R1]
                LDR     R1,=TIM2_SR
                STR     R2,[R1]
                LDR     R1,=TIM2_CR1
                MOV     R2,#1
                STR     R2,[R1]
                LDR     R1,=TIM2_SR
delay_us_loop
                LDR     R2,[R1]
                TST     R2,#1
                BEQ     delay_us_loop
                LDR     R1,=TIM2_CR1
                MOV     R2,#0
                STR     R2,[R1]
delay_us_fim
                POP     {R0,R1,R2,LR}
                BX      LR

; Atraso em milissegundos (R0 = ms)
delay_ms
                PUSH    {R0,R4,LR}
                MOV     R4,R0
delay_ms_loop
                CMP     R4,#0
                BEQ     delay_ms_fim
                MOV     R0,#1000
                BL      delay_us
                SUBS    R4,R4,#1
                BNE     delay_ms_loop
delay_ms_fim
                POP     {R0,R4,LR}
                BX      LR

; Leitura do potenciometro (PB1 / ADC1_IN9) com media de 8 amostras
le_adc
                PUSH    {R1,R2,R3,R4,R5,LR}
                MOV     R3,#8
                MOV     R4,#0
                LDR     R5,=0x0FFF

le_adc_amostra
                LDR     R1,=ADC1_CR2
                LDR     R2,[R1]
                ORR     R2,R2,#0x00400000  ; SWSTART=1
                STR     R2,[R1]
                LDR     R1,=ADC1_SR
le_adc_wait
                LDR     R2,[R1]
                TST     R2,#0x02
                BEQ     le_adc_wait
                LDR     R1,=ADC1_DR
                LDR     R0,[R1]
                AND     R0,R0,R5
                ADD     R4,R4,R0
                SUBS    R3,R3,#1
                BNE     le_adc_amostra

                MOV     R0,R4
                LSR     R0,R0,#3
                CMP     R0,#32
                IT      LT
                MOVLT   R0,#0
                POP     {R1,R2,R3,R4,R5,LR}
                BX      LR
                LTORG

; Envia nibble em R5[3:0] com RS em R6 preservando PA0..PA2
lcd_send_nibble
                PUSH    {R0,R1,R2,R3,R7,LR}

                AND     R7,R5,#0x08
                LSL     R2,R7,#8  ; bit 3 -> PA11 (D7)
                AND     R7,R5,#0x04
                LSL     R7,R7,#3  ; bit 2 -> PA5  (D6)
                ORR     R2,R2,R7
                AND     R7,R5,#0x02
                LSL     R7,R7,#5  ; bit 1 -> PA6  (D5)
                ORR     R2,R2,R7
                AND     R7,R5,#0x01
                LSL     R7,R7,#8  ; bit 0 -> PA8  (D4)
                ORR     R2,R2,R7
                ORR     R2,R2,R6

                LDR     R1,=GPIOA_ODR
                LDR     R3,=LCD_MASK
                LDR     R0,[R1]
                BIC     R0,R0,R3
                ORR     R0,R0,R2
                STR     R0,[R1]
                MOV     R0,#2
                BL      delay_us

                LDR     R0,[R1]
                ORR     R0,R0,#LCD_EN
                STR     R0,[R1]
                MOV     R0,#2
                BL      delay_us

                LDR     R0,[R1]
                BIC     R0,R0,#LCD_EN
                STR     R0,[R1]
                MOV     R0,#2
                BL      delay_us

                POP     {R0,R1,R2,R3,R7,LR}
                BX      LR

; Envia comando de 8 bits em R4 para o LCD
lcd_command
                PUSH    {R0,R5,R6,LR}
                MOV     R6,#0
                LSR     R5,R4,#4
                AND     R5,R5,#0x0F
                BL      lcd_send_nibble
                AND     R5,R4,#0x0F
                BL      lcd_send_nibble

                CMP     R4,#0x01
                BEQ     lcd_cmd_longo
                CMP     R4,#0x02
                BEQ     lcd_cmd_longo
                MOV     R0,#50
                BL      delay_us
                B       lcd_cmd_fim
lcd_cmd_longo
                MOV     R0,#2
                BL      delay_ms
lcd_cmd_fim
                POP     {R0,R5,R6,LR}
                BX      LR

; Envia caractere ASCII em R4 para o LCD
lcd_data
                PUSH    {R0,R5,R6,LR}
                LDR     R6,=LCD_RS
                LSR     R5,R4,#4
                AND     R5,R5,#0x0F
                BL      lcd_send_nibble
                AND     R5,R4,#0x0F
                BL      lcd_send_nibble
                MOV     R0,#50
                BL      delay_us
                POP     {R0,R5,R6,LR}
                BX      LR

; Inicializa LCD em modo 4 bits, 1 linha (0x20)
lcd_init
                PUSH    {R0,R4,R5,R6,LR}
                MOV     R0,#50
                BL      delay_ms

                MOV     R6,#0
                MOV     R5,#0x03
                BL      lcd_send_nibble
                MOV     R0,#5
                BL      delay_ms

                MOV     R5,#0x03
                BL      lcd_send_nibble
                MOV     R0,#1
                BL      delay_ms

                MOV     R5,#0x03
                BL      lcd_send_nibble
                MOV     R0,#1
                BL      delay_ms

                MOV     R5,#0x02
                BL      lcd_send_nibble
                MOV     R0,#1
                BL      delay_ms

                MOV     R4,#0x20
                BL      lcd_command
                MOV     R4,#0x0C
                BL      lcd_command
                MOV     R4,#0x01
                BL      lcd_command
                MOV     R4,#0x06
                BL      lcd_command
                POP     {R0,R4,R5,R6,LR}
                BX      LR

; Escreve string terminada em 0 apontada por R0
lcd_string
                PUSH    {R0,R4,LR}
lcd_str_loop
                LDRB    R4,[R0],#1
                CMP     R4,#0
                BEQ     lcd_str_fim
                BL      lcd_data
                B       lcd_str_loop
lcd_str_fim
                POP     {R0,R4,LR}
                BX      LR

; Atualiza LEDs ld1..ld3 (PA0..PA2) conforme R0[2:0]
atualiza_leds
                PUSH    {R0,R1,R2,LR}
                LDR     R1,=GPIOA_ODR
                LDR     R2,[R1]
                BIC     R2,R2,#0x07
                AND     R0,R0,#0x07
                ORR     R2,R2,R0
                STR     R2,[R1]
                POP     {R0,R1,R2,LR}
                BX      LR

; Mostra 3 caracteres apontados por R0 na posicao 0x8C
lcd_mostra_nota
                PUSH    {R0,R4,LR}
                MOV     R4,#0x8C
                BL      lcd_command
                BL      lcd_string
                POP     {R0,R4,LR}
                BX      LR

; Imprime numero 0..99 em R0 com 2 digitos
lcd_print_2dig
                PUSH    {R0,R1,R2,R3,R4,LR}
                MOV     R2,#10
                UDIV    R1,R0,R2
                MLS     R3,R1,R2,R0
                ADD     R4,R1,#'0'
                BL      lcd_data
                ADD     R4,R3,#'0'
                BL      lcd_data
                POP     {R0,R1,R2,R3,R4,LR}
                BX      LR

; Exibe nota (R0) e frequencia em Hz (R1) no LCD
lcd_mostra_hz
                PUSH    {R0,R1,R2,R3,R4,R5,R6,LR}
                MOV     R5,R0
                MOV     R6,R1

                MOV     R4,#0x80
                BL      lcd_command
                MOV     R0,R5
                BL      lcd_string
                MOV     R4,#' '
                BL      lcd_data

                MOV     R2,#0
                LDR     R3,=10000
                UDIV    R1,R6,R3
                MLS     R6,R1,R3,R6
                CMP     R1,#0
                BEQ     hz_sp4
                MOV     R2,#1
                ADD     R4,R1,#'0'
                B       hz_wr4
hz_sp4          MOV     R4,#' '
hz_wr4          BL      lcd_data

                LDR     R3,=1000
                UDIV    R1,R6,R3
                MLS     R6,R1,R3,R6
                ORR     R0,R1,R2
                CMP     R0,#0
                BEQ     hz_sp3
                MOV     R2,#1
                ADD     R4,R1,#'0'
                B       hz_wr3
hz_sp3          MOV     R4,#' '
hz_wr3          BL      lcd_data

                MOV     R3,#100
                UDIV    R1,R6,R3
                MLS     R6,R1,R3,R6
                ORR     R0,R1,R2
                CMP     R0,#0
                BEQ     hz_sp2
                MOV     R2,#1
                ADD     R4,R1,#'0'
                B       hz_wr2
hz_sp2          MOV     R4,#' '
hz_wr2          BL      lcd_data

                MOV     R3,#10
                UDIV    R1,R6,R3
                MLS     R6,R1,R3,R6
                ORR     R0,R1,R2
                CMP     R0,#0
                BEQ     hz_sp1
                ADD     R4,R1,#'0'
                B       hz_wr1
hz_sp1          MOV     R4,#' '
hz_wr1          BL      lcd_data

                ADD     R4,R6,#'0'
                BL      lcd_data

                LDR     R0,=str_hz_oit
                BL      lcd_string
                LDR     R1,=var_oitava
                LDR     R4,[R1]
                ADD     R4,R4,#'0'
                BL      lcd_data

                POP     {R0,R1,R2,R3,R4,R5,R6,LR}
                BX      LR
                LTORG

; Exibe oitava e timbre no LCD
atualiza_lcd
                PUSH    {R0,R1,R2,R3,R4,LR}

                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_oitava
                BL      lcd_string
                LDR     R1,=var_oitava
                LDR     R4,[R1]
                ADD     R4,R4,#'0'
                BL      lcd_data

                LDR     R0,=str_timbre
                BL      lcd_string
                LDR     R1,=var_timbre
                LDR     R0,[R1]
                MOV     R2,#10
                UDIV    R1,R0,R2
                MLS     R3,R1,R2,R0
                ADD     R4,R1,#'0'
                BL      lcd_data
                ADD     R4,R3,#'0'
                BL      lcd_data
                MOV     R4,#'%'
                BL      lcd_data
                MOV     R4,#' '
                BL      lcd_data
                LDR     R0,=str_traco
                BL      lcd_string
                MOV     R4,#' '
                BL      lcd_data

                POP     {R0,R1,R2,R3,R4,LR}
                BX      LR

; Strings constantes do LCD
str_oitava      DCB     "Oit:",0
str_timbre      DCB     " T:",0
str_traco       DCB     "---",0
str_mel         DCB     "MEL",0
str_hz_oit      DCB     "Hz Oit",0
str_arp_maj     DCB     " ARP MAJ Oit",0
str_arp_min     DCB     " ARP MIN Oit",0
                ALIGN   4
tabela_nomes_notas
                DCB     "C  ",0
                DCB     "C# ",0
                DCB     "D  ",0
                DCB     "D# ",0
                DCB     "E  ",0
                DCB     "F  ",0
                DCB     "F# ",0
                DCB     "G  ",0
                DCB     "G# ",0
                DCB     "A  ",0
                DCB     "A# ",0
                DCB     "B  ",0
                ALIGN   4
                LTORG

;             1..4  (SW1..SW4: controle de oitava e timbre)

; Varre teclas (ativo-baixo): 0=nenhuma, 1..4=ctrl, 5..16=notas, 17=SW12
identifica_tecla
                PUSH    {R1,R2,R3,LR}

                LDR     R1,=GPIOA_IDR
                LDR     R1,[R1]
                LDR     R2,=GPIOB_IDR
                LDR     R2,[R2]
                LDR     R3,=GPIOC_IDR
                LDR     R3,[R3]

                TST     R2,#0x1000  ; SW1  (PB12) -> Oitava -
                BEQ     ret_sw1
                TST     R2,#0x2000  ; SW2  (PB13) -> Oitava +
                BEQ     ret_sw2
                TST     R2,#0x4000  ; SW3  (PB14) -> Timbre -5%
                BEQ     ret_sw3
                TST     R2,#0x8000  ; SW4  (PB15) -> Timbre +5%
                BEQ     ret_sw4
                TST     R2,#0x0800  ; SW12 (PB11) -> Melodia programada
                BEQ     ret_sw12

                TST     R2,#0x0020  ; SW5  (PB5)  -> C  (Do)
                BEQ     ret_c
                TST     R2,#0x0400  ; SW13 (PB10) -> C# (Do#)
                BEQ     ret_cs
                TST     R2,#0x0010  ; SW6  (PB4)  -> D  (Re)
                BEQ     ret_d
                TST     R1,#0x0080  ; SW14 (PA7)  -> D# (Re#)
                BEQ     ret_ds
                TST     R2,#0x0008  ; SW7  (PB3)  -> E  (Mi)
                BEQ     ret_e
                TST     R1,#0x0008  ; SW8  (PA3)  -> F  (Fa)
                BEQ     ret_f
                TST     R3,#0x8000  ; SW15 (PC15) -> F# (Fa#)
                BEQ     ret_fs
                TST     R1,#0x0010  ; SW9  (PA4)  -> G  (Sol)
                BEQ     ret_g
                TST     R3,#0x4000  ; SW16 (PC14) -> G# (Sol#)
                BEQ     ret_gs
                TST     R2,#0x0100  ; SW10 (PB8)  -> A  (La)
                BEQ     ret_a
                TST     R3,#0x2000  ; SW17 (PC13) -> A# (La#)
                BEQ     ret_as
                TST     R2,#0x0200  ; SW11 (PB9)  -> B  (Si)
                BEQ     ret_b

                MOV     R0,#0
                B       id_fim

ret_sw1         MOV     R0,#1
                B       id_fim
ret_sw2         MOV     R0,#2
                B       id_fim
ret_sw3         MOV     R0,#3
                B       id_fim
ret_sw4         MOV     R0,#4
                B       id_fim
ret_c           MOV     R0,#5
                B       id_fim
ret_cs          MOV     R0,#6
                B       id_fim
ret_d           MOV     R0,#7
                B       id_fim
ret_ds          MOV     R0,#8
                B       id_fim
ret_e           MOV     R0,#9
                B       id_fim
ret_f           MOV     R0,#10
                B       id_fim
ret_fs          MOV     R0,#11
                B       id_fim
ret_g           MOV     R0,#12
                B       id_fim
ret_gs          MOV     R0,#13
                B       id_fim
ret_a           MOV     R0,#14
                B       id_fim
ret_as          MOV     R0,#15
                B       id_fim
ret_b           MOV     R0,#16
                B       id_fim
ret_sw12        MOV     R0,#17

id_fim
                POP     {R1,R2,R3,LR}
                BX      LR

; Ajusta oitava (SW1/SW2: 1..8) ou timbre (SW3/SW4: 5..95%)
atualiza_escala_timbre
                PUSH    {R0,R1,R2,R4,LR}
                MOV     R4,R0

                CMP     R4,#1
                BEQ     ctrl_oitava1
                CMP     R4,#2
                BEQ     ctrl_oitava2
                CMP     R4,#3
                BEQ     ctrl_timbre_menos
                CMP     R4,#4
                BEQ     ctrl_timbre_mais
                B       ctrl_fim

ctrl_oitava1
                LDR     R1,=var_oitava
                LDR     R2,[R1]
                CMP     R2,#1
                BLE     ctrl_debounce
                SUB     R2,R2,#1
                STR     R2,[R1]
                B       ctrl_debounce

ctrl_oitava2
                LDR     R1,=var_oitava
                LDR     R2,[R1]
                CMP     R2,#8
                BGE     ctrl_debounce
                ADD     R2,R2,#1
                STR     R2,[R1]
                B       ctrl_debounce

ctrl_timbre_menos
                LDR     R1,=var_timbre
                LDR     R2,[R1]
                CMP     R2,#5
                BLE     ctrl_debounce
                SUB     R2,R2,#5
                STR     R2,[R1]
                B       ctrl_debounce

ctrl_timbre_mais
                LDR     R1,=var_timbre
                LDR     R2,[R1]
                CMP     R2,#95
                BGE     ctrl_debounce
                ADD     R2,R2,#5
                STR     R2,[R1]

ctrl_debounce
                MOV     R0,#20
                BL      delay_ms
ctrl_espera_soltar
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     ctrl_espera_soltar
                MOV     R0,#20
                BL      delay_ms

ctrl_fim
                POP     {R0,R1,R2,R4,LR}
                BX      LR

; Toca nota (R0=5..16) com bending, Hz no LCD, arpejo e LEDs
toca_nota
                PUSH    {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,R12,LR}

                MOV     R4,R0
                SUB     R1,R4,#5

                LDR     R2,=0x054A
                LSR     R2,R2,R1
                AND     R2,R2,#1
                LSL     R2,R2,#1
                ORR     R12,R2,#1

                LDR     R2,=var_arpejo
                LDR     R2,[R2]
                CMP     R2,#0
                BNE     toca_arpejo

                LDR     R2,=var_oitava
                LDR     R2,[R2]
                SUB     R2,R2,#1
                MOV     R3,#12
                MLA     R1,R2,R3,R1

                LDR     R2,=tabela_arr
                LDR     R5,[R2,R1,LSL #2]
                ADD     R3,R1,#2
                LDR     R6,[R2,R3,LSL #2]
                SUB     R7,R5,R6

                LDR     R2,=var_timbre
                LDR     R8,[R2]
                MOV     R9,#0
                LDR     R10,=TIM3_ARR
                LDR     R11,=TIM3_CCR3

toca_loop
                BL      le_adc

                MOV     R3,R0
                MOV     R0,R12
                CMP     R3,#0
                IT      NE
                ORRNE   R0,R0,#0x04
                BL      atualiza_leds
                MOV     R0,R3

                MUL     R1,R7,R0
                LSR     R1,R1,#12
                SUB     R2,R5,R1

                MOV     R3,#100
                MUL     R1,R2,R8
                UDIV    R1,R1,R3

                STR     R2,[R10]
                STR     R1,[R11]

                LDR     R0,=4000000
                ADD     R1,R2,#1
                UDIV    R1,R0,R1
                CMP     R1,R9
                BEQ     toca_chk_tecla
                MOV     R9,R1
                SUB     R3,R4,#5
                LDR     R2,=tabela_nomes_notas
                ADD     R0,R2,R3,LSL #2
                BL      lcd_mostra_hz

toca_chk_tecla
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     toca_loop
                B       toca_sair

toca_arpejo
                MOV     R9,R2
                MOV     R5,R1
                MOV     R6,R4
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R2,=tabela_nomes_notas
                ADD     R0,R2,R5,LSL #2
                BL      lcd_string
                CMP     R9,#1
                ITE     EQ
                LDREQ   R0,=str_arp_maj
                LDRNE   R0,=str_arp_min
                BL      lcd_string
                LDR     R1,=var_oitava
                LDR     R4,[R1]
                ADD     R4,R4,#'0'
                BL      lcd_data
                MOV     R4,R6

                LDR     R2,=var_oitava
                LDR     R2,[R2]
                SUB     R2,R2,#1
                MOV     R3,#12
                MLA     R5,R2,R3,R5
                LDR     R2,=var_timbre
                LDR     R8,[R2]
                MOV     R6,#0
                LDR     R10,=TIM3_ARR
                LDR     R11,=TIM3_CCR3

arp_passo_loop
                MOV     R7,#0
                CMP     R6,#1
                BNE     arp_chk2
                CMP     R9,#1
                ITE     EQ
                MOVEQ   R7,#4
                MOVNE   R7,#3
                B       arp_aplica
arp_chk2
                CMP     R6,#2
                IT      EQ
                MOVEQ   R7,#7

arp_aplica
                ADD     R1,R5,R7
                CMP     R1,#95
                IT      GT
                MOVGT   R1,#95

                LDR     R2,=tabela_arr
                LDR     R3,[R2,R1,LSL #2]
                ADD     R1,R1,#2
                LDR     R2,[R2,R1,LSL #2]
                SUB     R7,R3,R2

                BL      le_adc
                MOV     R1,R0
                MOV     R0,R12
                CMP     R1,#0
                IT      NE
                ORRNE   R0,R0,#0x04
                BL      atualiza_leds

                MUL     R2,R7,R1
                LSR     R2,R2,#12
                SUB     R2,R3,R2
                MOV     R3,#100
                MUL     R1,R2,R8
                UDIV    R1,R1,R3
                STR     R2,[R10]
                STR     R1,[R11]

                MOV     R7,#5
arp_hold
                MOV     R0,#10
                BL      delay_ms
                BL      identifica_tecla
                CMP     R0,R4
                BNE     toca_sair
                SUBS    R7,R7,#1
                BNE     arp_hold

                ADD     R6,R6,#1
                CMP     R6,#3
                IT      GE
                MOVGE   R6,#0
                B       arp_passo_loop

toca_sair
                MOV     R0,#0
                STR     R0,[R11]
                BL      atualiza_leds
                BL      atualiza_lcd

                POP     {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,R12,LR}
                BX      LR
                LTORG

; Menu da tecla SW12 (SW1/SW2 navegam, SW12 executa)
menu_melodias
                PUSH    {R0,R1,R2,R4,LR}

                MOV     R0,#20
                BL      delay_ms
menu_wait_ini
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     menu_wait_ini
                MOV     R0,#20
                BL      delay_ms

menu_desenha
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R1,=var_musica
                LDR     R1,[R1]
                CMP     R1,#7
                BEQ     menu_desenha_arp
                LDR     R2,=tabela_nomes_melodias
                LDR     R0,[R2,R1,LSL #2]
                BL      lcd_string
                B       menu_loop

menu_desenha_arp
                LDR     R1,=var_arpejo
                LDR     R1,[R1]
                LDR     R2,=tabela_nomes_arpejo
                LDR     R0,[R2,R1,LSL #2]
                BL      lcd_string

menu_loop
                BL      identifica_tecla
                CMP     R0,#0
                BEQ     menu_loop

                CMP     R0,#1  ; SW1 -> opcao anterior (0..7)
                BEQ     menu_ant
                CMP     R0,#2  ; SW2 -> proxima opcao (0..7)
                BEQ     menu_prox
                CMP     R0,#17  ; SW12 -> executa opcao selecionada
                BEQ     menu_executar

                MOV     R4,R0
                MOV     R0,#20
                BL      delay_ms
menu_wait_sair
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     menu_wait_sair
                MOV     R0,#20
                BL      delay_ms
                B       menu_fim

menu_ant
                LDR     R1,=var_musica
                LDR     R2,[R1]
                SUBS    R2,R2,#1
                IT      LT
                MOVLT   R2,#8
                STR     R2,[R1]
                MOV     R4,#1
                B       menu_deb_troca

menu_prox
                LDR     R1,=var_musica
                LDR     R2,[R1]
                ADD     R2,R2,#1
                CMP     R2,#9
                IT      GE
                MOVGE   R2,#0
                STR     R2,[R1]
                MOV     R4,#2

menu_deb_troca
                MOV     R0,#20
                BL      delay_ms
menu_wait_sw
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     menu_wait_sw
                MOV     R0,#20
                BL      delay_ms
                B       menu_desenha

menu_executar
                LDR     R1,=var_musica
                LDR     R1,[R1]
                CMP     R1,#5
                BLT     menu_go_mel
                CMP     R1,#5
                BEQ     menu_go_rec
                CMP     R1,#6
                BEQ     menu_go_play
                CMP     R1,#7
                BEQ     menu_go_arp
                BL      jogo_genius
                B       menu_fim

menu_go_mel
                BL      toca_melodia
                B       menu_fim
menu_go_rec
                BL      grava_melodia
                B       menu_fim
menu_go_play
                BL      toca_gravacao
                B       menu_fim
menu_go_arp
                LDR     R1,=var_arpejo
                LDR     R2,[R1]
                ADD     R2,R2,#1
                CMP     R2,#3
                IT      GE
                MOVGE   R2,#0
                STR     R2,[R1]
                MOV     R4,#17
                B       menu_deb_troca

menu_fim
                POP     {R0,R1,R2,R4,LR}
                BX      LR
                LTORG

; Toca musica selecionada com velocidade (BPM) no potenciometro
toca_melodia
                PUSH    {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}

                MOV     R0,#20
                BL      delay_ms
mel_wait_soltar
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     mel_wait_soltar
                MOV     R0,#20
                BL      delay_ms

                LDR     R1,=var_musica
                LDR     R1,[R1]
                LDR     R2,=tabela_ptr_melodias
                LDR     R6,[R2,R1,LSL #2]

                LDR     R1,=var_oitava
                LDR     R1,[R1]
                CMP     R1,#7
                IT      GT
                MOVGT   R1,#7
                SUB     R1,R1,#1
                MOV     R2,#12
                MUL     R5,R1,R2

                LDR     R7,=var_timbre
                LDR     R7,[R7]
                MOV     R8,#100
                LDR     R9,=TIM3_ARR
                LDR     R10,=TIM3_CCR3
                MOV     R11,#0x03

mel_prox_nota
                LDRB    R1,[R6],#1
                LDRB    R4,[R6],#1
                CMP     R1,#0xFF
                BEQ     mel_fim

                CMP     R1,#0xFE
                BEQ     mel_pausa

                ADD     R1,R1,R5
                LDR     R2,=tabela_arr
                LDR     R2,[R2,R1,LSL #2]
                MUL     R3,R2,R7
                UDIV    R3,R3,R8
                STR     R2,[R9]
                STR     R3,[R10]

                EOR     R11,R11,#0x06
                MOV     R0,R11
                BL      atualiza_leds
                B       mel_duracao

mel_pausa
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds

mel_duracao
                BL      le_adc
                MOV     R2,#10
                MUL     R0,R0,R2
                LSR     R0,R0,#12
                MOV     R2,#15
                SUB     R0,R2,R0
                BL      delay_ms

                BL      identifica_tecla
                CMP     R0,#17  ; SW12 -> interrompe imediatamente
                BEQ     mel_cancelada
                SUBS    R4,R4,#1
                BNE     mel_duracao

                MOV     R0,#0
                STR     R0,[R10]
                MOV     R0,#35
                BL      delay_ms
                B       mel_prox_nota

mel_cancelada
                MOV     R0,#0
                STR     R0,[R10]
                MOV     R0,#20
                BL      delay_ms
mel_wait_canc
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     mel_wait_canc
                MOV     R0,#20
                BL      delay_ms

mel_fim
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds

                POP     {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}
                BX      LR
                LTORG

; Grava ate 32 notas em SRAM (buf_rec)
grava_melodia
                PUSH    {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}

                MOV     R0,#20
                BL      delay_ms
rec_wait_ini
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     rec_wait_ini
                MOV     R0,#20
                BL      delay_ms

                LDR     R6,=buf_rec
                MOV     R7,#0
                LDR     R9,=TIM3_ARR
                LDR     R10,=TIM3_CCR3

rec_tela
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_rec_hdr
                BL      lcd_string
                MOV     R0,R7
                BL      lcd_print_2dig
                LDR     R0,=str_rec_tail  ; "/32 SW12=Fim" (10 chars -> 16 total)
                BL      lcd_string

rec_loop
                CMP     R7,#32
                BGE     rec_finaliza
                BL      identifica_tecla
                CMP     R0,#0
                BEQ     rec_loop

                CMP     R0,#17  ; SW12 encerra gravacao
                BEQ     rec_finaliza

                CMP     R0,#5
                BLT     rec_ctrl  ; SW1..SW4 ajusta oitava/timbre gravando

                MOV     R4,R0
                SUB     R5,R4,#5
                LDR     R1,=var_oitava
                LDR     R1,[R1]
                SUB     R1,R1,#1
                MOV     R2,#12
                MLA     R5,R1,R2,R5

                LDR     R2,=tabela_arr
                LDR     R2,[R2,R5,LSL #2]
                LDR     R1,=var_timbre
                LDR     R1,[R1]
                MOV     R3,#100
                MUL     R1,R2,R1
                UDIV    R1,R1,R3
                STR     R2,[R9]
                STR     R1,[R10]

                MOV     R0,#0x01
                BL      atualiza_leds

                MOV     R8,#0
rec_segura
                MOV     R0,#10
                BL      delay_ms
                ADD     R8,R8,#1
                CMP     R8,#250
                BGE     rec_salva_nota
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     rec_segura

rec_salva_nota
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds
                STRB    R5,[R6],#1
                STRB    R8,[R6],#1
                ADD     R7,R7,#1
                B       rec_tela

rec_ctrl
                BL      atualiza_escala_timbre
                B       rec_loop

rec_finaliza
                MOV     R0,#0xFF
                STRB    R0,[R6],#1
                MOV     R0,#0
                STRB    R0,[R6]
                LDR     R1,=var_rec_len
                STR     R7,[R1]

                MOV     R0,#20
                BL      delay_ms
rec_wait_fim
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     rec_wait_fim
                MOV     R0,#20
                BL      delay_ms

                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_salvo1
                BL      lcd_string
                MOV     R0,R7
                BL      lcd_print_2dig
                LDR     R0,=str_salvo2
                BL      lcd_string
                MOV     R0,#800
                BL      delay_ms

                POP     {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}
                BX      LR
                LTORG

; Reproduz melodia gravada em SRAM (buf_rec)
toca_gravacao
                PUSH    {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}

                MOV     R0,#20
                BL      delay_ms
ply_wait_ini
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     ply_wait_ini
                MOV     R0,#20
                BL      delay_ms

                LDR     R1,=var_rec_len
                LDR     R1,[R1]
                CMP     R1,#0
                BNE     ply_inicia

                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_vazio
                BL      lcd_string
                MOV     R0,#800
                BL      delay_ms
                B       ply_fim

ply_inicia
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_toc_grav
                BL      lcd_string

                LDR     R6,=buf_rec
                LDR     R7,=var_timbre
                LDR     R7,[R7]
                MOV     R8,#100
                LDR     R9,=TIM3_ARR
                LDR     R10,=TIM3_CCR3
                MOV     R11,#0x03

ply_prox
                LDRB    R1,[R6],#1
                LDRB    R4,[R6],#1
                CMP     R1,#0xFF
                BEQ     ply_fim

                LDR     R2,=tabela_arr
                LDR     R2,[R2,R1,LSL #2]
                MUL     R3,R2,R7
                UDIV    R3,R3,R8
                STR     R2,[R9]
                STR     R3,[R10]

                EOR     R11,R11,#0x06
                MOV     R0,R11
                BL      atualiza_leds

ply_dur
                BL      le_adc
                MOV     R2,#10
                MUL     R0,R0,R2
                LSR     R0,R0,#12
                MOV     R2,#15
                SUB     R0,R2,R0
                BL      delay_ms

                BL      identifica_tecla
                CMP     R0,#17
                BEQ     ply_canc
                SUBS    R4,R4,#1
                BNE     ply_dur

                MOV     R0,#0
                STR     R0,[R10]
                MOV     R0,#35
                BL      delay_ms
                B       ply_prox

ply_canc
                MOV     R0,#0
                STR     R0,[R10]
                MOV     R0,#20
                BL      delay_ms
ply_wait_canc
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     ply_wait_canc
                MOV     R0,#20
                BL      delay_ms

ply_fim
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds

                POP     {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}
                BX      LR
                LTORG

; Jogo de memoria musical Genius (SW5=C, SW6=D, SW7=E, SW8=F)
jogo_genius
                PUSH    {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}

                MOV     R0,#20
                BL      delay_ms
gen_wait_ini
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     gen_wait_ini
                MOV     R0,#20
                BL      delay_ms

                LDR     R1,=TIM3_CNT
                LDR     R2,[R1]
                BL      le_adc
                EOR     R2,R2,R0
                LDR     R1,=var_rng
                LDR     R0,[R1]
                EOR     R0,R0,R2
                STR     R0,[R1]

                MOV     R5,#0
                LDR     R6,=buf_genius
                LDR     R9,=TIM3_ARR
                LDR     R10,=TIM3_CCR3

gen_novo_nivel
                CMP     R5,#32
                BGE.W   gen_vitoria

                LDR     R1,=var_rng
                LDR     R0,[R1]
                LDR     R2,=1103515245
                MUL     R0,R0,R2
                LDR     R2,=12345
                ADD     R0,R0,R2
                STR     R0,[R1]
                LSR     R0,R0,#16
                AND     R0,R0,#3
                STRB    R0,[R6,R5]
                ADD     R5,R5,#1

                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_gen_nv
                BL      lcd_string
                MOV     R0,R5
                BL      lcd_print_2dig
                LDR     R0,=str_esp4
                BL      lcd_string

                MOV     R0,#350
                BL      delay_ms

                MOV     R7,#0
gen_play_seq
                LDRB    R0,[R6,R7]
                BL      gen_toca_passo
                MOV     R0,#120
                BL      delay_ms
                ADD     R7,R7,#1
                CMP     R7,R5
                BLT     gen_play_seq

                MOV     R7,#0
gen_le_seq
                BL      identifica_tecla
                CMP     R0,#0
                BEQ     gen_le_seq
                CMP     R0,#17  ; SW12 -> sair do jogo
                BEQ     gen_sair_sw12

                MOV     R4,R0
                MOV     R8,#0xFF
                CMP     R4,#5
                IT      EQ
                MOVEQ   R8,#0
                CMP     R4,#7
                IT      EQ
                MOVEQ   R8,#1
                CMP     R4,#9
                IT      EQ
                MOVEQ   R8,#2
                CMP     R4,#10
                IT      EQ
                MOVEQ   R8,#3
                CMP     R8,#0xFF
                BEQ     gen_le_seq

                MOV     R0,R8
                BL      gen_toca_passo
gen_wait_solta
                BL      identifica_tecla
                CMP     R0,R4
                BEQ     gen_wait_solta
                MOV     R0,#20
                BL      delay_ms

                LDRB    R1,[R6,R7]
                CMP     R8,R1
                BNE     gen_errou

                ADD     R7,R7,#1
                CMP     R7,R5
                BLT     gen_le_seq

                MOV     R0,#250
                BL      delay_ms
                B       gen_novo_nivel

gen_errou
                LDR     R0,=61154
                STR     R0,[R9]
                LDR     R0,=15000
                STR     R0,[R10]
                MOV     R0,#0x07
                BL      atualiza_leds
                MOV     R0,#400
                BL      delay_ms
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds

                SUB     R5,R5,#1
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_gen_fim
                BL      lcd_string
                MOV     R0,R5
                BL      lcd_print_2dig
                LDR     R0,=str_esp3
                BL      lcd_string
                MOV     R0,#1500
                BL      delay_ms
                B       gen_fim

gen_vitoria
                MOV     R4,#0x80
                BL      lcd_command
                LDR     R0,=str_gen_win
                BL      lcd_string
                MOV     R0,#1500
                BL      delay_ms
                B       gen_fim

gen_sair_sw12
                MOV     R0,#20
                BL      delay_ms
gen_wait_sw12
                BL      identifica_tecla
                CMP     R0,#17
                BEQ     gen_wait_sw12
                MOV     R0,#20
                BL      delay_ms

gen_fim
                MOV     R0,#0
                STR     R0,[R10]
                BL      atualiza_leds
                POP     {R0,R1,R2,R3,R4,R5,R6,R7,R8,R9,R10,R11,LR}
                BX      LR

; Toca passo do Genius (R0=0..3) com LED correspondente
gen_toca_passo
                PUSH    {R0,R1,R2,R3,R4,LR}
                LDR     R1,=tabela_gen_idx
                LDRB    R2,[R1,R0]  ; Indice na tabela_arr (Oitava 4)
                LDR     R1,=tabela_gen_led
                LDRB    R4,[R1,R0]

                LDR     R1,=tabela_arr
                LDR     R2,[R1,R2,LSL #2]
                LDR     R1,=var_timbre
                LDR     R1,[R1]
                MOV     R3,#100
                MUL     R1,R2,R1
                UDIV    R1,R1,R3

                LDR     R3,=TIM3_ARR
                STR     R2,[R3]
                LDR     R3,=TIM3_CCR3
                STR     R1,[R3]

                MOV     R0,R4
                BL      atualiza_leds
                MOV     R0,#280
                BL      delay_ms

                MOV     R0,#0
                STR     R0,[R3]
                BL      atualiza_leds
                POP     {R0,R1,R2,R3,R4,LR}
                BX      LR

                ALIGN   4
                LTORG

;   Oitava 3 (indices 24..35) = Tabela 1 "oitava 1" (261,63 .. 493,88 Hz)
;   Oitava 4 (indices 36..47) = Tabela 1 "oitava 2" (523,26 .. 987,76 Hz)
                ALIGN   4

; Tabela de ARR (TIM3 @ 4 MHz) para 8 oitavas + C10/C#10
tabela_arr
; Oitava 1: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD     61154, 57723, 54484, 51424, 48538, 45814
                DCD     43243, 40816, 38525, 36363, 34322, 32396
; Oitava 2: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD     30577, 28861, 27241, 25712, 24269, 22907
                DCD     21621, 20408, 19262, 18181, 17160, 16197
; Oitava 3: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD     15288, 14430, 13620, 12855, 12134, 11453
                DCD     10810, 10203,  9631,  9090,  8580,  8098
; Oitava 4: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD      7643,  7215,  6810,  6427,  6066,  5726
                DCD      5405,  5101,  4815,  4544,  4289,  4049
; Oitava 5: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD      3821,  3607,  3404,  3213,  3033,  2862
                DCD      2702,  2550,  2407,  2272,  2144,  2024
; Oitava 6: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD      1910,  1803,  1702,  1606,  1516,  1431
                DCD      1350,  1275,  1203,  1135,  1072,  1011
; Oitava 7: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD       955,   901,   850,   803,   757,   715
                DCD       675,   637,   601,   567,   535,   505
; Oitava 8: C, C#, D, D#, E, F, F#, G, G#, A, A#, B
                DCD       477,   450,   425,   401,   378,   357
                DCD       337,   318,   300,   283,   267,   252
; Extras (+1 tom para A#8 e B8): C10, C#10
                DCD       238,   224

                ALIGN   4

; Tabelas das 5 musicas (pares nota, duracao; 0xFE=pausa, 0xFF=fim)
tabela_ptr_melodias
                DCD     melodia_ode
                DCD     melodia_jaws
                DCD     melodia_parabens
                DCD     melodia_mary
                DCD     melodia_pokemon

tabela_nomes_melodias
                DCD     str_m1
                DCD     str_m2
                DCD     str_m3
                DCD     str_m4
                DCD     str_m5
                DCD     str_m6
                DCD     str_m7
                DCD     str_m8_off
                DCD     str_m9

tabela_nomes_arpejo
                DCD     str_m8_off
                DCD     str_m8_maj
                DCD     str_m8_min

str_m1          DCB     "1:Ode Alegria   ",0
str_m2          DCB     "2:Jaws (Filme)  ",0
str_m3          DCB     "3:Parabens      ",0
str_m4          DCB     "4:Mary Lamb     ",0
str_m5          DCB     "5:Pokemon       ",0
str_m6          DCB     "6:Gravar (REC)  ",0
str_m7          DCB     "7:Tocar Grav.   ",0
str_m8_off      DCB     "8:Arpejo: OFF   ",0
str_m8_maj      DCB     "8:Arpejo: MAIOR ",0
str_m8_min      DCB     "8:Arpejo: MENOR ",0
str_m9          DCB     "9:Jogo Genius   ",0

str_rec_hdr     DCB     "REC:",0
str_rec_tail    DCB     "/32 SW12=X",0
str_salvo1      DCB     "Salvo! ",0
str_salvo2      DCB     " notas ",0
str_vazio       DCB     "Nada gravado!   ",0
str_toc_grav    DCB     "Tocando Grav... ",0
str_gen_nv      DCB     "Genius Nv:",0
str_gen_fim     DCB     "Errou! Pts:",0
str_gen_win     DCB     "GENIUS! 32/32!  ",0
str_esp4        DCB     "    ",0
str_esp3        DCB     "   ",0

tabela_gen_idx  DCB     36, 38, 40, 41
tabela_gen_led  DCB     0x01, 0x02, 0x04, 0x07
                ALIGN   4

; 1. Ode a Alegria (Beethoven)
melodia_ode
                DCB     4,28,  4,28,  5,28,  7,28
                DCB     7,28,  5,28,  4,28,  2,28
                DCB     0,28,  0,28,  2,28,  4,28
                DCB     4,42,  2,14,  2,56
                DCB     4,28,  4,28,  5,28,  7,28
                DCB     7,28,  5,28,  4,28,  2,28
                DCB     0,28,  0,28,  2,28,  4,28
                DCB     2,42,  0,14,  0,56
                DCB     0xFF,0x00

; 2. Tema de Tubarao (Jaws - John Williams): E-F acelerando
melodia_jaws
                DCB     4,50,  5,30,  0xFE,40
                DCB     4,45,  5,28,  0xFE,32
                DCB     4,32,  5,22,  0xFE,18
                DCB     4,28,  5,20,  4,28,  5,20
                DCB     4,20,  5,15,  4,20,  5,15
                DCB     4,15,  5,12,  4,15,  5,12
                DCB     4,11,  5,10,  4,11,  5,10
                DCB     4,10,  5,10,  4,10,  5,10,  8,55
                DCB     0xFF,0x00

; 3. Parabens pra Voce (Happy Birthday)
melodia_parabens
                DCB     0,20,  0,15,  2,35,  0,35,  5,35,  4,65
                DCB     0,20,  0,15,  2,35,  0,35,  7,35,  5,65
                DCB     0,20,  0,15, 12,35,  9,35,  5,35,  4,35,  2,55
                DCB    10,20, 10,15,  9,35,  5,35,  7,35,  5,70
                DCB     0xFF,0x00

; 4. Mary Had a Little Lamb
melodia_mary
                DCB     4,28,  2,28,  0,28,  2,28
                DCB     4,28,  4,28,  4,56
                DCB     2,28,  2,28,  2,56
                DCB     4,28,  7,28,  7,56
                DCB     4,28,  2,28,  0,28,  2,28
                DCB     4,28,  4,28,  4,28,  4,28
                DCB     2,28,  2,28,  4,28,  2,28,  0,64
                DCB     0xFF,0x00

; 5. Tema de Pokemon (abertura completa)
melodia_pokemon
                ; Intro
                DCB     9,14,  9,14,  7,14,  9,24, 12,22,  9,18,  7,20,  4,28, 0xFE,12
                DCB     5,14,  5,14,  4,14,  5,24,  9,22,  7,20,  5,20,  4,32, 0xFE,14
                ; Verso 1
                DCB     9,18,  9,18,  9,18,  9,26,  9,18,  7,20,  4,22,  0,36, 0xFE,10
                DCB     0,18,  9,24,  9,20,  7,20,  5,20,  7,44, 0xFE,14
                DCB     5,18, 10,24, 10,20, 10,24, 10,18,  9,20,  7,22,  5,36, 0xFE,10
                DCB     5,18,  9,24,  9,20,  7,20,  5,20,  9,44, 0xFE,14
                ; Verso 2
                DCB     9,18,  9,18,  9,18,  9,26,  9,18,  7,20,  4,22,  0,36, 0xFE,10
                DCB     0,18,  9,24,  9,20,  7,20,  5,20,  7,44, 0xFE,14
                DCB     5,18, 10,24, 10,20, 10,24, 10,18,  9,20,  7,22,  5,36, 0xFE,10
                DCB     5,18,  9,24,  9,20,  7,20,  9,20, 12,48, 0xFE,12
                ; Refrao 1
                DCB    12,20, 14,20, 16,40, 0xFE,10, 14,16, 12,16,  9,20,  7,20,  9,40, 0xFE,10
                DCB     9,18, 12,20, 14,32, 0xFE,10, 12,16, 14,16, 16,22, 14,18, 12,18,  9,40, 0xFE,12
                DCB    12,20, 14,20, 16,40, 0xFE,10, 16,16, 14,16, 12,22, 14,22, 16,36, 0xFE,10
                DCB    16,16, 17,18, 19,22, 17,18, 16,20, 14,22, 12,44, 0xFE,12
                ; Refrao 2 e Final
                DCB    12,20, 14,20, 16,40, 0xFE,10, 14,16, 12,16,  9,20,  7,20,  9,40, 0xFE,10
                DCB     9,18, 12,20, 14,32, 0xFE,10, 12,16, 14,16, 16,22, 14,18, 12,18,  9,40, 0xFE,12
                DCB    12,18, 14,20, 16,22, 14,20, 12,20, 14,20, 16,38, 0xFE,10
                DCB    16,20, 17,20, 19,44, 0xFE,12
                DCB    14,16, 12,16,  9,18,  7,18,  9,34, 0xFE,10
                DCB    14,16, 12,16,  9,18,  7,18, 12,34, 0xFE,10
                DCB    12,22, 14,22, 16,64
                DCB     0xFF,0x00

                ALIGN   4
                END
