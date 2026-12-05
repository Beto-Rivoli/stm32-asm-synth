# STM32 Assembly Musical Keyboard (ELTD13A)

Sintetizador e teclado musical de onda quadrada desenvolvido **100% em Assembly ARM Thumb-2 (Cortex-M3)** para o microcontrolador **STM32F103C8** (placa **PQDB-Blue_Pill** — UNIFEI), utilizando **Keil µVision (ARM Compiler 6 / `armasm`)**.

---

## Funcionalidades

### Núcleo Musical
- **8 oitavas completas (`Oit:1` a `Oit:8`)** cobrindo de `65,41 Hz` a `15.804,27 Hz`, com 12 notas cromáticas (`C` a `B`) geradas via **PWM em hardware (`TIM3_CH3` @ 4 MHz)**.
- **Controle de timbre (*duty cycle*)** de `05%` a `95%` em passos de `5%` (`SW3`/`SW4`), com inicialização em `05%`.
- **Pitch Bending / Sliding contínuo (+1 tom)** via potenciômetro (`ADC1_IN9`, 12 bits) com média móvel de 8 amostras, zona morta contra ruído e aritmética inteira de ponto fixo (`LSR #12`).
- **Auto-detecção de clock (`72 MHz PLL` vs `8 MHz HSI`)** via `RCC_CFGR[3:2]`, garantindo afinação exata e atrasos precisos em ambos os cenários.
- **Display LCD 16×2 (`WC1602A`)** em modo 4 bits (`0x20`, alto contraste), exibindo oitava, timbre e **frequência real em Hz em tempo real** durante o *bending* (`C#   277Hz Oit3`).
- **Sinalização visual nos LEDs (`ld1`–`ld3`)**: nota ativa (`ld1`), nota sustenida (`ld2`) e *bending* ativo (`ld3`).

### Menu de Recursos Extras (`SW12`)
Pressione **`SW12`** para abrir o menu (navegação com `SW1`/`SW2`, confirmação/parada com `SW12`, qualquer outra tecla sai):

| Opção | Recurso | Descrição |
|---|---|---|
| `1`–`5` | **5 Músicas Programadas** | *Ode à Alegria*, *Jaws (Tubarão)*, *Parabéns*, *Mary Had a Little Lamb* e **Tema de Pokémon (abertura completa)**, com **controle de velocidade (BPM) em tempo real pelo potenciômetro** (`0,67×` a `2×`). |
| `6` | **Gravador em SRAM (`REC`)** | Grava até **32 notas** tocadas ao vivo com duração real (em blocos de 10 ms) no buffer `buf_rec` em SRAM, permitindo trocar oitava/timbre durante a gravação. |
| `7` | **Reprodutor (`PLAY`)** | Reproduz a melodia gravada em SRAM respeitando o timbre atual e o controle de BPM no potenciômetro. |
| `8` | **Arpejador 8-bit (NES)** | Alterna entre `OFF`, **Acorde Maior** (`+0/+4/+7`) e **Acorde Menor** (`+0/+3/+7`), simulando polifonia num único buzzer (com suporte a *bending* ao vivo). |
| `9` | **Jogo Genius (Simon Says)** | Jogo de memória musical usando `SW5` (C), `SW6` (D), `SW7` (E) e `SW8` (F), com gerador pseudoaleatório LCG semeado por `TIM3_CNT ^ ADC` e placar no LCD. |

---

## Arquitetura do Sistema

```mermaid
flowchart TD
    A["__main"] --> B["config_inicial (Clock, AFIO, GPIO, TIM2, TIM3 PWM, ADC1, LCD)"]
    B --> C["atualiza_lcd (Oit:3 T:05% ---)"]
    C --> D["identifica_tecla"]
    D -->|"SW1..SW4"| E["atualiza_escala_timbre + debounce"]
    E --> C
    D -->|"Notas C..B"| F["toca_nota (PWM + Bending + Hz / Arpejador + LEDs)"]
    F --> D
    D -->|"SW12"| G["menu_melodias (9 opcoes)"]
    G --> C
```

---

## Mapeamento de Hardware (`PQDB-Blue_Pill`)

| Componente | Pinos (STM32F103C8) | Observação |
|---|---|---|
| **Buzzer (`bz1`)** | `PB0` (`TIM3_CH3`) | Saída AF Push-Pull (PWM Mode 1 com `ARPE=1`, `OC3PE=1`) |
| **Potenciômetro (`pot`)** | `PB1` (`ADC1_IN9`) | Entrada analógica 12 bits, 239,5 ciclos + calibração |
| **LCD (`WC1602A`)** | `EN=PA12`, `RS=PA15`, `D4=PA8`, `D5=PA6`, `D6=PA5`, `D7=PA11` | Modo 4 bits; máscara `0x9960` preserva `PA0..PA2` |
| **LEDs (`ld1`–`ld3`)** | `PA0`, `PA1`, `PA2` | Saída Push-Pull |
| **Teclas de Controle** | `SW1=PB12`, `SW2=PB13`, `SW3=PB14`, `SW4=PB15`, `SW12=PB11` | Ativo em nível baixo (pull-up externo de 10 kΩ) |
| **Teclas de Notas** | `C=PB5`, `C#=PB10`, `D=PB4`, `D#=PA7`, `E=PB3`, `F=PA3`, `F#=PC15`, `G=PA4`, `G#=PC14`, `A=PB8`, `A#=PC13`, `B=PB9` | `AFIO_MAPR = 0x02000000` libera `PA15`, `PB3` e `PB4` do JTAG |

---

## Estrutura do Repositório

```text
.
├── main.s                                               # Implementação completa em Assembly ARM
├── trabFinal.uvprojx                                    # Projeto Keil µVision (STM32F103C8)
├── RTE/                                                 # Startup e SystemInit (72 MHz)
├── Esquemaeletrico.pdf                                  # Esquema elétrico da placa PQDB-Blue_Pill
├── Laboratório de microcontroladores (ELTD13A).pdf      # Proposta do projeto
└── README.md
```

---

## Como Compilar e Gravar (Keil µVision)

1. Abra `trabFinal.uvprojx` no **Keil µVision 5** (com o pacote `Keil::STM32F1xx_DFP` instalado).
2. Verifique em **Manage Run-Time Environment** se `CMSIS → CORE` e `Device → Startup` estão habilitados.
3. Em **Options for Target → Debug**, selecione seu gravador (ex.: **ST-Link Debugger**).
4. Compile com **`F7`** (*Build*) e grave na placa com **`F8`** (*Download*).

---

## Disciplina

Projeto avaliativo desenvolvido para a disciplina **ELTD13A — Laboratório de Microcontroladores** (UNIFEI).
